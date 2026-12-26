-- sobel_top.vhd
-- Pipeline Sobel : window_3x3 -> gradient_xy -> magnitude -> threshold (3 etages).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity sobel_top is
  generic (
    G_WIDTH  : positive := 128;
    G_HEIGHT : positive := 128
  );
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;     -- synchrone, actif haut
    valid_in  : in  std_logic;
    pixel_in  : in  pixel_t;
    thr_in    : in  pixel_t;
    valid_out : out std_logic;
    mag_out   : out pixel_t;
    edge_out  : out pixel_t
  );
end entity sobel_top;

architecture rtl of sobel_top is

  constant C_PIPE : positive := 3;   -- etages apres la fenetre

  signal w00, w01, w02 : pixel_t;
  signal w10, w11, w12 : pixel_t;
  signal w20, w21, w22 : pixel_t;

  signal gx_c, gy_c : grad_t;        -- combinatoire
  signal gx_r, gy_r : grad_t  := (others => '0');   -- etage 1
  signal mag_c      : pixel_t;
  signal mag_r      : pixel_t := (others => '0');   -- etage 2
  signal edge_c     : pixel_t;
  signal edge_r     : pixel_t := (others => '0');   -- etage 3
  signal mag_o      : pixel_t := (others => '0');   -- etage 3

begin

  u_win : entity work.window_3x3
    generic map (G_WIDTH => G_WIDTH)
    port map (clk => clk, rst => rst, en => valid_in, pix_in => pixel_in,
              w00 => w00, w01 => w01, w02 => w02,
              w10 => w10, w11 => w11, w12 => w12,
              w20 => w20, w21 => w21, w22 => w22);

  u_ctrl : entity work.ctrl_fsm
    generic map (G_WIDTH => G_WIDTH, G_HEIGHT => G_HEIGHT, G_PIPE => C_PIPE)
    port map (clk => clk, rst => rst, valid_in => valid_in,
              win_valid => open, valid_out => valid_out);

  u_grad : entity work.gradient_xy
    port map (w00 => w00, w01 => w01, w02 => w02,
              w10 => w10, w11 => w11, w12 => w12,
              w20 => w20, w21 => w21, w22 => w22,
              gx => gx_c, gy => gy_c);

  u_mag : entity work.magnitude
    port map (gx => gx_r, gy => gy_r, mag => mag_c);

  u_thr : entity work.threshold
    port map (mag => mag_r, thr => thr_in, edge_out => edge_c);

  -- registres de pipeline (valid_out accompagne les donnees)
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        gx_r   <= (others => '0');
        gy_r   <= (others => '0');
        mag_r  <= (others => '0');
        edge_r <= (others => '0');
        mag_o  <= (others => '0');
      else
        gx_r   <= gx_c;       -- etage 1
        gy_r   <= gy_c;
        mag_r  <= mag_c;      -- etage 2
        edge_r <= edge_c;     -- etage 3
        mag_o  <= mag_r;
      end if;
    end if;
  end process;

  mag_out  <= mag_o;
  edge_out <= edge_r;

end architecture rtl;
