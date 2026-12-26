-- magnitude.vhd
-- Norme L1 saturee : min(|Gx| + |Gy|, 255).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity magnitude is
  port (
    gx, gy : in  grad_t;
    mag    : out pixel_t
  );
end entity magnitude;

architecture rtl of magnitude is
  signal sum : sum_t := (others => '0');
begin

  sum <= abs_grad(gx) + abs_grad(gy);
  mag <= sat8(sum);

end architecture rtl;
