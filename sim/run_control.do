vlib work
vlog rtl/control.v tb/tb_control.v
vsim tb_control
add wave /tb_control/clk
add wave -radix unsigned /tb_control/dut/state
add wave -radix binary /tb_control/sigs
run -all
