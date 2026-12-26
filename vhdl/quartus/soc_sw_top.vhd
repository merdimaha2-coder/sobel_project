-- soc_sw_top.vhd : wrapper top-level autour du sous-systeme Platform Designer soc_sw.
library ieee;
use ieee.std_logic_1164.all;

entity soc_sw_top is
  port (clk, reset_n : in std_logic);
end entity;

architecture rtl of soc_sw_top is
  component soc_sw is
    port (clk_clk : in std_logic; reset_reset_n : in std_logic);
  end component;
begin
  u0 : soc_sw port map (clk_clk => clk, reset_reset_n => reset_n);
end architecture;
