vlib work
vlog rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/branch_cmp.v rtl/control.v rtl/datapath.v rtl/cpu.v tb/tb_branch.v
vsim tb_branch
add wave /tb_branch/clk
add wave -radix unsigned /tb_branch/pc /tb_branch/dut/ctl/state /tb_branch/halted
add wave /tb_branch/dut/taken
add wave -radix hex /tb_branch/dut/dp/ir
add wave -radix decimal /tb_branch/dut/dp/rff/regs 
run -all
