-- threshold.vhd
-- Binarisation stricte : 255 si mag > thr, sinon 0.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity threshold is
  port (
    mag      : in  pixel_t;
    thr      : in  pixel_t;
    edge_out : out pixel_t
  );
end entity threshold;

architecture rtl of threshold is
begin

  edge_out <= (others => '1') when mag > thr else (others => '0');

end architecture rtl;
