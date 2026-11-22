# RV32I RISC-V Processor on the DE1-SoC

A 32-bit RISC-V (RV32I) processor written from scratch in Verilog, targeting the Intel Cyclone V FPGA on the Terasic DE1-SoC board. The core is a multi-cycle design: a control FSM driving a datapath through fetch, decode, execute, memory and writeback. It supports the RV32I arithmetic, logic, compare and shift instructions plus word loads and stores, and runs hand-encoded programs (Fibonacci, multiply-by-shifts, a branchless sort) from on-chip block RAM.

The focus is on the architecture itself: every module is verified on its own before integration, and the finished core is compared against a hardwired single-purpose FSM to show what a programmable processor buys you.

Built for ECE241 (Digital Systems) at the University of Toronto, Fall 2026. **Work in progress:** the repo is updated as each module is completed and verified.

## Status

The core runs programs in simulation: an 8-instruction test (`addi`, `add`, `sub`, `sw`, `lw`, negative immediate, `slt`) completes in 42 cycles (CPI 5.25) with every register and memory value checked.

| Module | File | What it does | Verified |
| --- | --- | --- | --- |
| ALU | `rtl/alu.v` | All 10 RV32I operations: add, sub, and, or, xor, sll, srl, sra, slt, sltu | 15 self-checking tests, 0 errors; also tested on the board |
| Register file | `rtl/regfile.v` | 32 × 32-bit registers, 2 combinational read ports, 1 synchronous write port, x0 hard-wired to zero | 35 self-checking tests, 0 errors |
| Immediate generator | `rtl/immgen.v` | Extracts and sign-extends the immediate for all five formats (I, S, B, U, J) | 14 hand-encoded instructions, 0 errors |
| Decoder | `rtl/decoder.v` | Register fields, instruction-type flags, and the 4-bit ALU operation `{instr[30], funct3}` | 13 hand-encoded instructions, 0 errors |
| Control FSM | `rtl/control.v` | 7-state multi-cycle FSM (FETCH, FETCH_WAIT, DECODE, EXECUTE, MEM, MEM_WAIT, WRITEBACK) driving 9 control signals | State and all 9 signals checked every cycle for add, addi, lw, sw and an unsupported instruction |
| Datapath | `rtl/datapath.v` | PC, IR, A, B, ALUOut and MDR registers, ALU-source and writeback muxes, PC + 4 | Through the full-core test |
| CPU top | `rtl/cpu.v` | Control FSM + datapath, with instruction and data memory ports | Test program with simulated 1-cycle-latency memories, 0 errors |
| Board top + block RAM | | Programs in `.mif`, single-step on KEY1, register/PC on HEX displays | In progress |
| Extras | | EBREAK halt, cycle counter, switch-selected programs, hardware-vs-software comparison | Planned |

### Multi-cycle timing

| Instruction | States | Cycles |
| --- | --- | --- |
| ALU (R/I-type) | FETCH → FETCH_WAIT → DECODE → EXECUTE → WRITEBACK | 5 |
| `lw` | FETCH → FETCH_WAIT → DECODE → EXECUTE → MEM → MEM_WAIT → WRITEBACK | 7 |
| `sw` | FETCH → FETCH_WAIT → DECODE → EXECUTE → MEM | 5 |

The WAIT states exist because Cyclone V block RAM has a one-cycle synchronous read. Unsupported instructions return to FETCH without advancing the PC, so the core stalls on them (used as a halt).

## Verification

Every module gets a self-checking testbench before it is integrated. Each testbench drives the inputs, compares every output against an expected value, and prints PASS/FAIL with a final error count; nothing relies on reading waveforms by eye.

Test cases target the places these modules usually break:

- **ALU:** signed vs. unsigned comparison (`0xFFFFFFFF < 1` is true for SLT, false for SLTU), arithmetic vs. logical right shift (`0x80000000 >>> 4` must sign-fill), shift amounts of 0, 31 and 32 (only `b[4:0]` counts), and an unused opcode falling through to the default case.
- **Register file:** writes to x0 are ignored and x0 always reads 0, no write happens while write-enable is low, overwrites, and all 31 writable registers filled with distinct patterns and read back to prove addressing.
- **Decoder:** the I-type rule that bit 30 only matters for shift-right (`addi` with a negative immediate sets bit 30 but must still be ADD), `sra` vs `srl`, and every instruction-type flag.
- **Control FSM:** the state and all nine control signals are compared on every clock cycle, for each instruction class.
- **Full core:** a hand-encoded program runs against simulated memories with the same one-cycle read latency as the FPGA's block RAM; afterwards every register, the stored memory word, and the halted PC are checked.
- **Immediate generator:** real RV32I instructions encoded by hand, including negative offsets in every format and cases that isolate each scrambled B-type and J-type bit field (for example `beq … 2048`, which only sets the bit stored in `instr[7]`).

Tests were run in ModelSim (Intel FPGA Starter Edition) during development and also pass under Icarus Verilog.

## Running the tests

**ModelSim**, from the repo root:

```
do sim/run_alu.do
do sim/run_regfile.do
do sim/run_immgen.do
do sim/run_decoder.do
do sim/run_control.do
do sim/run_cpu.do
```

**Icarus Verilog** (free, any OS):

```
./sim/run_all.sh
```

## Repository layout

```
rtl/       synthesizable Verilog (plain Verilog-2001)
tb/        self-checking testbenches
sim/       ModelSim .do scripts and an Icarus runner
quartus/   Quartus Prime Lite 18.1 project files (device 5CSEMA5F31C6)
```

## Tools

Quartus Prime Lite 18.1, ModelSim – Intel FPGA Starter Edition, Icarus Verilog. Target board: Terasic DE1-SoC (Cyclone V 5CSEMA5F31C6).

## Roadmap

1. Board top level: block RAM loaded from `.mif`, single-step clock enable, HEX display of PC and a switch-selected register
2. Fibonacci, multiply-by-shift-and-add, and a branchless sorting network (using `slt` masks) as demo programs
3. EBREAK halt state, cycle counter, switch-selected reset vector ("one chip, many programs")
4. Hardware vs. software: the same Fibonacci as a hardwired FSM, compared on cycles, FPGA area and flexibility
5. Later: branches and jumps, `mul` (M extension), a 5-stage pipeline, and a UVM-based verification environment

## References

- [The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA](https://riscv.org/technical/specifications/)
