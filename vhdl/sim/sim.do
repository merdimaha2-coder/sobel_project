# Lancer depuis vhdl/sim : vsim -c -do sim.do cd vhdl/sim ; vsim -c -do sim.do
vlib work
vcom -2008 ../rtl/line_buffer.vhd ../rtl/window_3x3.vhd ../rtl/gradient_xy.vhd
vcom -2008 ../rtl/magnitude.vhd ../rtl/threshold.vhd ../rtl/ctrl_fsm.vhd ../rtl/sobel_top.vhd
vcom -2008 ../tb/tb_sobel_top.vhd
vsim work.tb_sobel_top
run -all
