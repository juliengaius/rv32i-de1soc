#!/usr/bin/env bash
# Runs every testbench with Icarus Verilog (free alternative to ModelSim).
# Usage: ./sim/run_all.sh   (from the repo root)
set -e
mkdir -p build
for m in alu regfile immgen decoder control; do
  iverilog -o build/$m.vvp rtl/$m.v tb/tb_$m.v
  printf '%-8s ' "$m"; vvp -n build/$m.vvp | grep -E "Done|FAIL"
done
# full core: every module + simulated memories, runs a test program
iverilog -o build/cpu.vvp rtl/alu.v rtl/regfile.v rtl/immgen.v rtl/decoder.v \
  rtl/control.v rtl/datapath.v rtl/cpu.v tb/tb_cpu.v
printf '%-8s ' "cpu"; vvp -n build/cpu.vvp | grep -E "Done|FAIL"
