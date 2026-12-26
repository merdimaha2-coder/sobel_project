-- tb_sobel_top.vhd
-- Banc de test : pilote sobel_top depuis input.txt et ecrit vhdl_mag.txt / vhdl_bin.txt.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.sobel_pkg.all;

entity tb_sobel_top is
  generic (
    G_WIDTH     : positive := 64;
    G_HEIGHT    : positive := 64;
    G_THRESHOLD : natural  := 100;
    G_IN_FILE   : string   := "data/vectors/input.txt";
    G_OUT_MAG   : string   := "data/vectors/vhdl_mag.txt";
    G_OUT_BIN   : string   := "data/vectors/vhdl_bin.txt";
    G_GAP_EVERY : natural  := 0;
    G_FLUSH     : natural  := 20
  );
end entity tb_sobel_top;

architecture sim of tb_sobel_top is

  constant CLK_PERIOD : time := 10 ns;

  signal clk       : std_logic := '0';
  signal rst       : std_logic := '1';
  signal done      : boolean   := false;
  signal valid_in  : std_logic := '0';
  signal pixel_in  : pixel_t   := (others => '0');
  signal thr_in    : pixel_t   := to_unsigned(G_THRESHOLD, PIX_W);
  signal valid_out : std_logic;
  signal mag_out   : pixel_t;
  signal edge_out  : pixel_t;

begin

  clk_gen : process
  begin
    while not done loop
      clk <= '0'; wait for CLK_PERIOD/2;
      clk <= '1'; wait for CLK_PERIOD/2;
    end loop;
    wait;
  end process;

  dut : entity work.sobel_top
    generic map (G_WIDTH => G_WIDTH, G_HEIGHT => G_HEIGHT)
    port map (clk => clk, rst => rst, valid_in => valid_in, pixel_in => pixel_in,
              thr_in => thr_in, valid_out => valid_out,
              mag_out => mag_out, edge_out => edge_out);

  run : process
    file f_in  : text open read_mode  is G_IN_FILE;
    file f_mag : text open write_mode is G_OUT_MAG;
    file f_bin : text open write_mode is G_OUT_BIN;
    variable l_in  : line;
    variable l_out : line;
    variable v     : integer;
    variable n_out : natural := 0;
    variable expected : natural := (G_WIDTH - 2) * (G_HEIGHT - 2);
t
    procedure tick is
    begin
      wait until rising_edge(clk);
      if valid_out = '1' then
        write(l_out, to_integer(mag_out));
        writeline(f_mag, l_out);
        write(l_out, to_integer(edge_out));
        writeline(f_bin, l_out);
        n_out := n_out + 1;
      end if;
    end procedure;

  begin
    
    rst <= '1'; valid_in <= '0';
    for i in 1 to 3 loop tick; end loop;
    rst <= '0';

    for i in 0 to G_WIDTH*G_HEIGHT - 1 loop
      readline(f_in, l_in);
      read(l_in, v);
      pixel_in <= to_unsigned(v, PIX_W);
      valid_in <= '1';
      tick;
      if G_GAP_EVERY > 0 and (i mod G_GAP_EVERY) = G_GAP_EVERY - 1 then
        valid_in <= '0';
        pixel_in <= to_unsigned(171, PIX_W);   -- donnee parasite, doit etre ignoree
        tick;
      end if;
    end loop;

    valid_in <= '0';
    for i in 1 to G_FLUSH loop tick; end loop;

    file_close(f_in);
    file_close(f_mag);
    file_close(f_bin);

    report "tb_sobel_top : " & integer'image(n_out) & " pixels de sortie (attendu "
           & integer'image(expected) & ")";
    if n_out = expected then
      report "PASS (nombre de pixels) ; comparaison pixel a pixel : 04_validate / compare";
    else
      report "FAIL : nombre de pixels de sortie incorrect" severity error;
    end if;
    done <= true;
    wait;
  end process run;

end architecture sim;
