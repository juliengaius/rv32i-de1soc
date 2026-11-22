vlib work
vlog rtl/decoder.v tb/tb_decoder.v
vsim tb_decoder
add wave -radix hex /tb_decoder/*
run -all
