# wave.do : signaux de tb_sobel_top groupes par etage du pipeline.

onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Horloge et entrees}
add wave -noupdate /tb_sobel_top/clk
add wave -noupdate /tb_sobel_top/rst
add wave -noupdate /tb_sobel_top/valid_in
add wave -noupdate -radix unsigned /tb_sobel_top/pixel_in
add wave -noupdate -radix unsigned /tb_sobel_top/thr_in

add wave -noupdate -divider {Controle (ctrl_fsm)}
add wave -noupdate -radix unsigned /tb_sobel_top/dut/u_ctrl/col_cnt
add wave -noupdate -radix unsigned /tb_sobel_top/dut/u_ctrl/row_cnt
add wave -noupdate /tb_sobel_top/dut/u_ctrl/win_r
add wave -noupdate /tb_sobel_top/dut/u_ctrl/pipe

add wave -noupdate -divider {Fenetre 3x3 (window_3x3)}
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w00
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w01
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w02
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w10
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w11
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w12
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w20
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w21
add wave -noupdate -radix unsigned /tb_sobel_top/dut/w22

add wave -noupdate -divider {Gradients (gradient_xy)}
add wave -noupdate -radix decimal /tb_sobel_top/dut/gx_c
add wave -noupdate -radix decimal /tb_sobel_top/dut/gy_c
add wave -noupdate -radix decimal /tb_sobel_top/dut/gx_r
add wave -noupdate -radix decimal /tb_sobel_top/dut/gy_r

add wave -noupdate -divider {Magnitude et seuil}
add wave -noupdate -radix unsigned /tb_sobel_top/dut/mag_c
add wave -noupdate -radix unsigned /tb_sobel_top/dut/mag_r
add wave -noupdate -radix unsigned /tb_sobel_top/dut/edge_c

add wave -noupdate -divider {Sorties}
add wave -noupdate /tb_sobel_top/valid_out
add wave -noupdate -radix unsigned /tb_sobel_top/mag_out
add wave -noupdate -radix unsigned /tb_sobel_top/edge_out

update
