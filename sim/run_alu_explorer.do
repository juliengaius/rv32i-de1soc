vlib work
vlog rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/branch_cmp.v rtl/control.v rtl/datapath.v rtl/cpu.v tb/tb_alu_explorer.v
vsim tb_alu_explorer
add wave /tb_alu_explorer/clk
add wave -radix unsigned /tb_alu_explorer/pc /tb_alu_explorer/dut/ctl/state /tb_alu_explorer/halted
add wave /tb_alu_explorer/dut/taken
add wave -radix hex /tb_alu_explorer/dut/dp/ir
add wave -radix decimal /tb_alu_explorer/dut/dp/rff/regs /tb_alu_explorer/disp
run -all
