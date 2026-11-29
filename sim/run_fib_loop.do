vlib work
vlog rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/branch_cmp.v rtl/control.v rtl/datapath.v rtl/cpu.v tb/tb_fib_loop.v
vsim tb_fib_loop
add wave /tb_fib_loop/clk
add wave -radix unsigned /tb_fib_loop/pc /tb_fib_loop/dut/ctl/state /tb_fib_loop/halted
add wave /tb_fib_loop/dut/taken
add wave -radix hex /tb_fib_loop/dut/dp/ir
add wave -radix decimal /tb_fib_loop/dut/dp/rff/regs /tb_fib_loop/disp
run -all
