-- window_3x3.vhd
-- Fenetre glissante 3x3 a partir du flux de pixels (balayage raster).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity window_3x3 is
  generic (
    G_WIDTH : positive := 128
  );
  port (
    clk, rst, en  : in  std_logic;
    pix_in        : in  pixel_t;
    w00, w01, w02 : out pixel_t;
    w10, w11, w12 : out pixel_t;
    w20, w21, w22 : out pixel_t
  );
end entity window_3x3;

architecture rtl of window_3x3 is

  type row_t is array (0 to 2) of pixel_t;  

  signal row1_in : pixel_t;   -- p[n-W]  (sortie du 1er line buffer)
  signal row0_in : pixel_t;   -- p[n-2W] (sortie du 2e line buffer)

  signal top_r : row_t := (others => (others => '0'));   
  signal mid_r : row_t := (others => (others => '0'));   
  signal bot_r : row_t := (others => (others => '0'));   

begin

  
  u_lb1 : entity work.line_buffer
    generic map (G_WIDTH => G_WIDTH)
    port map (clk => clk, rst => rst, en => en, din => pix_in, dout => row1_in);

  u_lb2 : entity work.line_buffer
    generic map (G_WIDTH => G_WIDTH)
    port map (clk => clk, rst => rst, en => en, din => row1_in, dout => row0_in);

  
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        top_r <= (others => (others => '0'));
        mid_r <= (others => (others => '0'));
        bot_r <= (others => (others => '0'));
      elsif en = '1' then
        top_r(0) <= top_r(1);  top_r(1) <= top_r(2);  top_r(2) <= row0_in;
        mid_r(0) <= mid_r(1);  mid_r(1) <= mid_r(2);  mid_r(2) <= row1_in;
        bot_r(0) <= bot_r(1);  bot_r(1) <= bot_r(2);  bot_r(2) <= pix_in;
      end if;
    end if;
  end process;

  w00 <= top_r(0);  w01 <= top_r(1);  w02 <= top_r(2);
  w10 <= mid_r(0);  w11 <= mid_r(1);  w12 <= mid_r(2);
  w20 <= bot_r(0);  w21 <= bot_r(1);  w22 <= bot_r(2);

end architecture rtl;
