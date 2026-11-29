# RV32I RISC-V Processor on the DE1-SoC

A 32-bit RISC-V (RV32I) processor written from scratch in Verilog, targeting the Intel Cyclone V FPGA on the Terasic DE1-SoC board. The core is a multi-cycle design: a control FSM driving a datapath through fetch, decode, execute, memory and writeback. It supports the RV32I arithmetic, logic, compare and shift instructions, word loads and stores, all six conditional branches, `jal`/`jalr`, and `ebreak` as a halt. Three demo programs written in RISC-V assembly live in on-chip block RAM at the same time, and the board switches choose which one runs.

Built for ECE241 (Digital Systems) at the University of Toronto, Fall 2026, with teammate Jason Cheng. **Work in progress:** the repo is updated as each piece is completed and verified.

## Status

The core runs on the board: Fibonacci executes on the DE1-SoC in single-step and run modes, with the program counter and FSM state on the LEDs and any register on the HEX displays. In simulation, branching, the HALT state, the switch-selected reset vector and all three demo programs pass their self-checking testbenches.

**Board results (Quartus Prime Lite 18.1, Cyclone V 5CSEMA5F31C6):** Fmax 123 MHz (the board clock is 50 MHz), about 850 ALMs (3% of the device), 18,432 block memory bits.

| Module | File | What it does | Verified |
| --- | --- | --- | --- |
| ALU | `rtl/alu.v` | All 10 RV32I operations: add, sub, and, or, xor, sll, srl, sra, slt, sltu | 15 self-checking tests, 0 errors; also tested on the board |
| Register file | `rtl/regfile.v` | 32 × 32-bit registers, 2 read ports, 1 synchronous write port, x0 hard-wired to zero, a debug read port | 35 self-checking tests, 0 errors |
| Immediate generator | `rtl/immgen.v` | Extracts and sign-extends the immediate for all five formats (I, S, B, U, J) | 14 hand-encoded instructions, 0 errors |
| Decoder | `rtl/decoder.v` | Register fields, instruction-type flags (including branch, `jal`, `jalr`, `ebreak`), and the 4-bit ALU operation | 13 hand-encoded instructions, 0 errors |
| Branch comparator | `rtl/branch_cmp.v` | Decides `taken` for beq, bne, blt, bge, bltu, bgeu (signed and unsigned) | Through the branch test program |
| Control FSM | `rtl/control.v` | 8-state multi-cycle FSM (adds HALT) driving the enables and the PC-source and writeback-source selects | State and every control signal checked per cycle, including branches, jumps, the clock-enable freeze and HALT |
| Datapath | `rtl/datapath.v` | PC, IR, A, B, ALUOut and MDR registers; ALU-source, writeback (ALU / memory / PC + 4) and next-PC (PC + 4 / PC + imm / jalr target) muxes; reset vector input | Through the full-core tests |
| CPU top | `rtl/cpu.v` | Control FSM + datapath, memory ports, clock enable, debug outputs for the display | 5 program-level testbenches, 0 errors |
| Board top | `rtl/riscv_top.v` | Block RAM, single-step / run control, SW8–7 program select, HEX and LED debug | Full-board testbench, 0 errors; runs on the DE1-SoC |
| Memories, step control, HEX | `rtl/imem.v`, `dmem.v`, `step_ctrl.v`, `hex7seg.v` | Instruction ROM and data RAM (1-cycle synchronous read), KEY1 step / SW9 run clock enable, 7-segment decoder | Through the full-board testbench |
| VGA display + memory-mapped I/O | | Split screen: a live view of the CPU (state, PC, IR, registers, listing arrow) beside each program's output | In progress |

### Multi-cycle timing

| Instruction | States | Cycles |
| --- | --- | --- |
| ALU (R/I-type) | FETCH → FETCH_WAIT → DECODE → EXECUTE → WRITEBACK | 5 |
| `lw` | FETCH → FETCH_WAIT → DECODE → EXECUTE → MEM → MEM_WAIT → WRITEBACK | 7 |
| `sw` | FETCH → FETCH_WAIT → DECODE → EXECUTE → MEM | 5 |
| Branch | FETCH → FETCH_WAIT → DECODE → EXECUTE (PC updated here) | 4 |
| `jal` / `jalr` | FETCH → FETCH_WAIT → DECODE → EXECUTE → WRITEBACK (link written, PC jumps) | 5 |
| `ebreak` | … → EXECUTE → HALT (stays until reset) | n/a |

The WAIT states exist because Cyclone V block RAM has a one-cycle synchronous read. Every control output is gated by a clock enable, so the whole CPU can be single-stepped one state per button press.

## Programs

Programs are written in RISC-V assembly, assembled to machine code with `tools/asm.py`, and combined into one image (`programs/programs.hex`) that initializes the instruction memory at compile time. On reset the PC starts at the address chosen by SW8–7, so one bitstream holds all three programs.

| SW8–7 | Program | Address | What it shows |
| --- | --- | --- | --- |
| 00 | `programs/fib_loop.s` | 0x000 | 24 Fibonacci terms (1 … 46,368) from a 7-instruction loop, then halts |
| 01 | `programs/alu_explorer.s` | 0x100 | Live ALU: operands from the switches, KEY2 cycles add / sub / and / or through an if / else-if chain; runs forever |
| 10 | `programs/sort.s` | 0x200 | Bubble sort of 6 numbers in data RAM with nested loops, before and after rows on screen, then halts |

Planned memory map: data RAM 0x000–0x3FF, switch and key inputs at 0x400–0x408, display RAM at 0x800–0x8FF. Programs reach 0x800 through a base register (`addi x31, x0, 1024`, then `sw …, 1024(x31)`), since a 12-bit immediate cannot encode 0x800 and `lui` is not implemented yet.

To rebuild after editing a program:

```
python tools/asm.py programs/fib_loop.s          # writes fib_loop.hex and fib_loop.lst (add 0x100 / 0x200 as a second argument for the others)
python tools/combine.py                           # writes programs/programs.hex
```

## Verification

Every module gets a self-checking testbench before it is integrated. Each testbench drives the inputs, compares every output against an expected value, and prints PASS/FAIL with a final error count; nothing relies on reading waveforms by eye.

Test cases target the places these modules usually break:

- **ALU:** signed vs. unsigned comparison (`0xFFFFFFFF < 1` is true for SLT, false for SLTU), arithmetic vs. logical right shift (`0x80000000 >>> 4` must sign-fill), shift amounts of 0, 31 and 32 (only `b[4:0]` counts), and an unused opcode falling through to the default case.
- **Register file:** writes to x0 are ignored and x0 always reads 0, no write happens while write-enable is low, overwrites, and all 31 writable registers filled with distinct patterns and read back to prove addressing.
- **Decoder:** the I-type rule that bit 30 only matters for shift-right (`addi` with a negative immediate sets bit 30 but must still be ADD), `sra` vs `srl`, and every instruction-type flag.
- **Control FSM:** the state and every control signal are compared on every clock cycle for each instruction class, plus taken and not-taken branches, `jal`, `jalr`, the clock-enable freeze, and `ebreak` locking the FSM in HALT.
- **Branches and jumps** (`tb_branch`): a loop Fibonacci driven by `bne`, all six branch types taken and not taken (signed and unsigned), a skipped instruction after each taken branch, a `jal`/`jalr` call and return, and a second program started from a different reset vector.
- **Demo programs:** each runs on the full core with memories modelled at one-cycle latency. The testbench also stands in for the I/O side: it supplies switch and key values, captures writes to display RAM, and flags any write outside the memory map. Every display word is checked (24 Fibonacci terms; 9 ALU cases including a negative result, op wrap-around and live switch changes; both sort rows plus the sorted array in RAM).
- **Board top level:** the whole design through `riscv_top`, checking that one KEY1 press advances exactly one state, that run mode reaches `ebreak` and freezes in HALT, and every register the HEX displays would show.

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
do sim/run_branch.do
do sim/run_fib_loop.do
do sim/run_alu_explorer.do
do sim/run_sort.do
```

**Icarus Verilog** (free, any OS), all of the above plus the board top level:

```
./sim/run_all.sh
```

## Repository layout

```
rtl/       synthesizable Verilog (plain Verilog-2001)
tb/        self-checking testbenches
programs/  demo programs (.s source, .hex machine code, .lst listing) and programs.hex
programs/test/  test programs used by the testbenches
tools/     asm.py (RV32I assembler for the subset used here) and combine.py
sim/       ModelSim .do scripts and an Icarus runner
quartus/   Quartus Prime Lite 18.1 project files (device 5CSEMA5F31C6)
```

## Tools

Quartus Prime Lite 18.1, ModelSim – Intel FPGA Starter Edition, Icarus Verilog, Python 3 (assembler). Target board: Terasic DE1-SoC (Cyclone V 5CSEMA5F31C6).

## Roadmap

1. Memory-mapped I/O and a dual-port display RAM, then the VGA split screen (CPU view + program output) at 320×240
2. All three programs on the board together, selected by SW8–7, with a full-speed run mode
3. `lui` / `auipc` to complete the integer base instructions
4. Later: `mul` (M extension), loading programs at runtime over UART instead of recompiling, a 5-stage pipeline, and a UVM-based verification environment

## Credits

Julien Gaius: CPU core (datapath, control, decoder, ALU, register file, branching, HALT) and the demo programs. Jason Cheng: board platform and display (memories, step control, HEX decoder, VGA). Testbenches and the assembler were developed with AI assistance.

## References

- [The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA](https://riscv.org/technical/specifications/)
