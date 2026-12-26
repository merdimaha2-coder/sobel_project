-- line_buffer.vhd
-- Retard d'une ligne complete : quand din = p[n], dout = p[n - G_WIDTH].

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity line_buffer is
  generic (
    G_WIDTH : positive := 128
  );
  port (
    clk  : in  std_logic;
    rst  : in  std_logic;      
    en   : in  std_logic;
    din  : in  pixel_t;
    dout : out pixel_t
  );
end entity line_buffer;

architecture rtl of line_buffer is
  type line_t is array (0 to G_WIDTH-1) of pixel_t;
  signal mem : line_t := (others => (others => '0'));
begin

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        mem <= (others => (others => '0'));
      elsif en = '1' then
        mem(0) <= din;
        for i in 1 to G_WIDTH-1 loop
          mem(i) <= mem(i-1);
        end loop;
      end if;
    end if;
  end process;

  dout <= mem(G_WIDTH-1);

end architecture rtl;
