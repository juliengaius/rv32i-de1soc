# Runs every testbench in one go. From the repo root (riscv/):   do sim/run_everything.do
# Each test prints "Done: N errors"; search the transcript for "Done" or "FAIL".
onbreak {resume}
transcript on
set root [pwd]

if {[file exists work]} {vdel -lib work -all}
vlib work
vlog rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/branch_cmp.v rtl/control.v rtl/datapath.v rtl/cpu.v \
     rtl/imem.v rtl/dmem.v rtl/hex7seg.v rtl/step_ctrl.v rtl/key_pulse.v rtl/op_counter.v rtl/view_toggle.v rtl/mmio.v rtl/disp_ram.v rtl/font_rom.v rtl/listing_rom.v \
     rtl/display_ctrl.v rtl/riscv_system.v \
     tb/tb_alu.v tb/tb_regfile.v tb/tb_immgen.v tb/tb_decoder.v tb/tb_control.v \
     tb/tb_cpu.v tb/tb_branch.v tb/tb_fib_loop.v tb/tb_alu_explorer.v tb/tb_sort.v tb/tb_display.v

foreach t {tb_alu tb_regfile tb_immgen tb_decoder tb_control tb_cpu tb_branch tb_fib_loop tb_alu_explorer tb_sort} {
	echo "==================== $t ===================="
	vsim -quiet $t
	run -all
	quit -sim
}

# the whole system with the display: its data files live in quartus/, like Quartus uses them
echo "==================== tb_display ===================="
cd quartus
vsim -quiet -lib $root/work tb_display
run -all
quit -sim
cd $root

echo "==================== all tests finished: search the transcript for FAIL ===================="
