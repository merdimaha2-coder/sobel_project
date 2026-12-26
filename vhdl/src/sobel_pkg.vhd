-- sobel_pkg.vhd
-- Types et fonctions communes (alignes avec sobel_lib.py)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package sobel_pkg is
  constant PIX_W  : natural := 8;    -- pixel : 0..255
  constant GRAD_W : natural := 12;   -- Gx, Gy : signe, plage [-1020, +1020]
  constant SUM_W  : natural := 12;   -- |Gx|+|Gy| : 0..2040
  constant PIX_MAX : natural := 255;

  subtype pixel_t is unsigned(PIX_W-1 downto 0);
  subtype grad_t  is signed(GRAD_W-1 downto 0);
  subtype sum_t   is unsigned(SUM_W-1 downto 0);

  function to_grad(p : pixel_t) return grad_t;
  function abs_grad(g : grad_t) return sum_t;
  function sat8(x : sum_t) return pixel_t;
end package sobel_pkg;


package body sobel_pkg is
  function to_grad(p : pixel_t) return grad_t is
  begin
    return signed(resize(p, GRAD_W));
  end function;

  function abs_grad(g : grad_t) return sum_t is
  begin
    return resize(unsigned(abs(g)), SUM_W);
  end function;

  function sat8(x : sum_t) return pixel_t is
  begin
    if x > PIX_MAX then
      return to_unsigned(PIX_MAX, PIX_W);
    else
      return resize(x, PIX_W);   -- x <= 255 : aucune perte
    end if;
  end function;
end package body sobel_pkg;
