-- ctrl_fsm.vhd
-- Compteurs ligne/colonne, win_valid et pipeline de validite.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ctrl_fsm is
  generic (
    G_WIDTH  : positive := 128;
    G_HEIGHT : positive := 128;
    G_PIPE   : positive := 3
  );
  port (
    clk, rst  : in  std_logic;
    valid_in  : in  std_logic;
    win_valid : out std_logic;
    valid_out : out std_logic
  );
end entity ctrl_fsm;

architecture rtl of ctrl_fsm is
  signal col_cnt : natural range 0 to G_WIDTH-1  := 0;
  signal row_cnt : natural range 0 to G_HEIGHT-1 := 0;
  signal win_r   : std_logic := '0';
  signal pipe    : std_logic_vector(0 to G_PIPE-1) := (others => '0');
begin

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        col_cnt <= 0;
        row_cnt <= 0;
        win_r   <= '0';
        pipe    <= (others => '0');
      else
        -- fenetre valide : pixel present ET au moins 2 lignes/colonnes avant
        if valid_in = '1' and row_cnt >= 2 and col_cnt >= 2 then
          win_r <= '1';
        else
          win_r <= '0';
        end if;

        -- retard de pipeline
        pipe <= win_r & pipe(0 to G_PIPE-2);

        -- compteurs
        if valid_in = '1' then
          if col_cnt = G_WIDTH-1 then
            col_cnt <= 0;
            if row_cnt = G_HEIGHT-1 then
              row_cnt <= 0;
            else
              row_cnt <= row_cnt + 1;
            end if;
          else
            col_cnt <= col_cnt + 1;
          end if;
        end if;
      end if;
    end if;
  end process;

  win_valid <= win_r;
  valid_out <= pipe(G_PIPE-1);

end architecture rtl;
