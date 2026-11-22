vlib work
vlog rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/control.v rtl/datapath.v rtl/cpu.v tb/tb_cpu.v
vsim tb_cpu
add wave /tb_cpu/clk
add wave -radix unsigned /tb_cpu/pc /tb_cpu/dut/ctl/state
add wave -radix hex /tb_cpu/dut/dp/ir
add wave -radix decimal /tb_cpu/dut/dp/aluout /tb_cpu/dut/dp/rff/regs
run -all
