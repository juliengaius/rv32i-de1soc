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
# whole board top level (imem loads fib.hex relative to quartus/, like Quartus does)
iverilog -o build/riscv_top.vvp $CORE rtl/imem.v rtl/dmem.v rtl/step_ctrl.v rtl/hex7seg.v rtl/riscv_top.v tb/tb_riscv_top.v
printf '%-13s ' "riscv_top"; (cd quartus && vvp -n ../build/riscv_top.vvp | grep -E "Done|FAIL")
