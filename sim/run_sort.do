vlib work
vlog rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/branch_cmp.v rtl/control.v rtl/datapath.v rtl/cpu.v tb/tb_sort.v
vsim tb_sort
add wave /tb_sort/clk
add wave -radix unsigned /tb_sort/pc /tb_sort/dut/ctl/state /tb_sort/halted
add wave /tb_sort/dut/taken
add wave -radix hex /tb_sort/dut/dp/ir
add wave -radix decimal /tb_sort/dut/dp/rff/regs /tb_sort/disp /tb_sort/ram
run -all
