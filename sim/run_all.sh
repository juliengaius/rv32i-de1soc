#!/usr/bin/env bash
# Runs every testbench with Icarus Verilog (free alternative to ModelSim).
# Usage: ./sim/run_all.sh   (from the repo root)
set -e
mkdir -p build
CORE="rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v rtl/branch_cmp.v rtl/control.v rtl/datapath.v rtl/cpu.v"
for m in alu regfile immgen decoder control; do
  iverilog -o build/$m.vvp rtl/$m.v tb/tb_$m.v
  printf '%-13s ' "$m"; vvp -n build/$m.vvp | grep -E "Done|FAIL"
done
# full core with simulated memories: test programs and the three demo programs
for t in cpu branch fib_loop alu_explorer sort; do
  iverilog -o build/$t.vvp $CORE tb/tb_$t.v
  printf '%-13s ' "$t"; vvp -n build/$t.vvp | grep -E "Done|FAIL"
done
# whole system with the display (imem, font, listing and screen files live in quartus/, like Quartus uses them)
SYS="rtl/imem.v rtl/dmem.v rtl/hex7seg.v rtl/step_ctrl.v rtl/key_pulse.v rtl/op_counter.v rtl/view_toggle.v rtl/mmio.v rtl/disp_ram.v rtl/font_rom.v rtl/listing_rom.v rtl/display_ctrl.v rtl/riscv_system.v"
iverilog -o build/display.vvp $CORE $SYS tb/tb_display.v
printf '%-13s ' "display"; (cd quartus && vvp -n ../build/display.vvp | grep -E "Done|FAIL")
