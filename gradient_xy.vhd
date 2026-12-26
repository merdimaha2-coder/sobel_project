-- gradient_xy.vhd
-- Calcul combinatoire de Gx et Gy (Sobel 3x3, sans multiplieur).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sobel_pkg.all;

entity gradient_xy is
  port (
    w00, w01, w02 : in  pixel_t;
    w10, w11, w12 : in  pixel_t;
    w20, w21, w22 : in  pixel_t;
    gx, gy        : out grad_t
  );
end entity gradient_xy;

architecture rtl of gradient_xy is
begin

  gx <= (to_grad(w02) + shift_left(to_grad(w12), 1) + to_grad(w22))
      - (to_grad(w00) + shift_left(to_grad(w10), 1) + to_grad(w20));

  gy <= (to_grad(w20) + shift_left(to_grad(w21), 1) + to_grad(w22))
      - (to_grad(w00) + shift_left(to_grad(w01), 1) + to_grad(w02));

end architecture rtl;
