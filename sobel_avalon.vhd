-- sobel_avalon.vhd
-- Esclave Avalon-MM 32 bits (latence lecture = 1 cycle) autour de sobel_top.
-- 0:CTRL(W) 1:THRESH(R/W) 2:PIXEL(W) 3:RESULT(R) 4:STATUS(R) 5:INFO(R) 6:COUNT(R)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity sobel_avalon is
  generic (
    G_WIDTH  : positive := 64;
    G_HEIGHT : positive := 64
  );
  port (
    clk           : in  std_logic;
    reset         : in  std_logic;  -- synchrone, actif haut
    avs_address   : in  std_logic_vector(2 downto 0);
    avs_write     : in  std_logic;
    avs_writedata : in  std_logic_vector(31 downto 0);
    avs_read      : in  std_logic;
    avs_readdata  : out std_logic_vector(31 downto 0)
  );
end entity sobel_avalon;

architecture rtl of sobel_avalon is
  constant A_CTRL   : natural := 0;
  constant A_THRESH : natural := 1;
  constant A_PIXEL  : natural := 2;
  constant A_RESULT : natural := 3;
  constant A_STATUS : natural := 4;
  constant A_INFO   : natural := 5;
  constant A_COUNT  : natural := 6;

  signal addr      : natural range 0 to 7;
  signal soft_rst  : std_logic := '0';
  signal core_rst  : std_logic;
  signal thr_r     : std_logic_vector(7 downto 0) := (others => '0');
  signal pix_r     : std_logic_vector(7 downto 0) := (others => '0');
  signal valid_r   : std_logic := '0';

  signal valid_out : std_logic;
  signal mag_out   : pixel_t;
  signal edge_out  : pixel_t;

  signal result_r  : std_logic_vector(15 downto 0) := (others => '0');
  signal avail_r   : std_logic := '0';
  signal ovr_r     : std_logic := '0';
  signal count_r   : unsigned(31 downto 0) := (others => '0');
  signal rdata_r   : std_logic_vector(31 downto 0) := (others => '0');
begin

  addr     <= to_integer(unsigned(avs_address));
  core_rst <= reset or soft_rst;

  u_core : entity work.sobel_top
    generic map (G_WIDTH => G_WIDTH, G_HEIGHT => G_HEIGHT)
    port map (
      clk       => clk,
      rst       => core_rst,
      valid_in  => valid_r,
      pixel_in  => pixel_t(pix_r),
      thr_in    => pixel_t(thr_r),
      valid_out => valid_out,
      mag_out   => mag_out,
      edge_out  => edge_out);

  
  p_write : process (clk)
  begin
    if rising_edge(clk) then
      soft_rst <= '0';
      valid_r  <= '0';
      if reset = '1' then
        thr_r <= (others => '0');
        pix_r <= (others => '0');
      elsif avs_write = '1' then
        case addr is
          when A_CTRL   => soft_rst <= avs_writedata(0);
          when A_THRESH => thr_r <= avs_writedata(7 downto 0);
          when A_PIXEL  =>
            pix_r   <= avs_writedata(7 downto 0);
            valid_r <= '1';
          when others   => null;
        end case;
      end if;
    end if;
  end process;

  p_result : process (clk)
  begin
    if rising_edge(clk) then
      if core_rst = '1' then
        result_r <= (others => '0');
        avail_r  <= '0';
        ovr_r    <= '0';
        count_r  <= (others => '0');
      elsif valid_out = '1' then
        result_r <= std_logic_vector(edge_out) & std_logic_vector(mag_out);
        avail_r  <= '1';
        count_r  <= count_r + 1;
        if avail_r = '1' and not (avs_read = '1' and addr = A_RESULT) then
          ovr_r <= '1';
        end if;
      elsif avs_read = '1' and addr = A_RESULT then
        avail_r <= '0';
      end if;
    end if;
  end process;

  
  p_read : process (clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        rdata_r <= (others => '0');
      elsif avs_read = '1' then
        case addr is
          when A_THRESH => rdata_r <= x"000000" & thr_r;
          when A_RESULT => rdata_r <= x"0000" & result_r;
          when A_STATUS => rdata_r <= (31 downto 2 => '0') & ovr_r & avail_r;
          when A_INFO   => rdata_r <= std_logic_vector(to_unsigned(G_HEIGHT, 16))
                                    & std_logic_vector(to_unsigned(G_WIDTH, 16));
          when A_COUNT  => rdata_r <= std_logic_vector(count_r);
          when others   => rdata_r <= (others => '0');
        end case;
      end if;
    end if;
  end process;

  avs_readdata <= rdata_r;

end architecture rtl;
