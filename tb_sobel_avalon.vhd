-- Banc Avalon-MM : ecrit les pixels et lit les resultats (VHDL-2008).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use std.env.all;

entity tb_sobel_avalon is
  generic (
  W : positive := 64; 
  H : positive := 64; 
  T : natural := 100;
  DIR : string := "../../data/vectors/"
  );
end entity;

architecture sim of tb_sobel_avalon is
  signal clk : std_logic := '0';
  signal reset : std_logic := '1';
  signal address : std_logic_vector(2 downto 0) := "000";
  signal wr, rd : std_logic := '0';
  signal wdata, rdata : std_logic_vector(31 downto 0) := (others => '0');
begin
  clk <= not clk after 5 ns;

  dut : entity work.sobel_avalon
    generic map (G_WIDTH => W, G_HEIGHT => H)
    port map (
      clk => clk,
      reset => reset,
      address => address, 
      write => wr,
      read => rd, 
      writedata => wdata, 
      readdata => rdata
    );

  stim : process
    file fin : text open read_mode is DIR & "input.txt";
    file fm : text open write_mode is DIR & "vhdl_mag.txt";
    file fb : text open write_mode is DIR & "vhdl_bin.txt";
    variable l : line;
    variable v, n, k : natural := 0;
    variable d : std_logic_vector(31 downto 0);

    procedure av_write(a : natural; x : natural) is
    begin
      address <= std_logic_vector(to_unsigned(a, 3));
      wdata <= std_logic_vector(to_unsigned(x, 32));
      wr <= '1';
      wait until falling_edge(clk);
      wr <= '0';
    end procedure;

    procedure av_read(a : natural; x : out std_logic_vector(31 downto 0)) is
    begin
      address <= std_logic_vector(to_unsigned(a, 3));
      rd <= '1';
      wait until falling_edge(clk);
      rd <= '0';
      x := rdata;
    end procedure;
  begin
    wait for 30 ns;
    wait until falling_edge(clk);
    reset <= '0';
    av_write(0, 1);                              
    wait until falling_edge(clk);
    av_write(1, T);                              

    while not endfile(fin) loop
      readline(fin, l);
      read(l, v);
      av_write(2, v);                            
      if n / W >= 2 and n mod W >= 2 then
        k := 0;
        loop
          av_read(4, d);                         
          exit when d(0) = '1';
          k := k + 1;
          assert k < 20 report "Timeout STATUS" severity failure;
        end loop;
        av_read(3, d);                           
        write(l, to_integer(unsigned(d(7 downto 0))));  writeline(fm, l);
        write(l, to_integer(unsigned(d(15 downto 8)))); writeline(fb, l);
      end if;
      n := n + 1;
    end loop;

    av_read(4, d);
    assert d(1) = '0' report "Depassement (overrun)" severity failure;
    av_read(6, d);
    assert to_integer(unsigned(d)) = (W-2)*(H-2) report "COUNT incorrect" severity failure;
    report "Simulation Avalon terminee";
    stop;
  end process;
end architecture;
