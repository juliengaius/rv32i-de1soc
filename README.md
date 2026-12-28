# RV32I RISC-V Processor on the DE1-SoC

A 32-bit RISC-V processor in Verilog, running on an Intel Cyclone V FPGA (Terasic DE1-SoC). It runs three assembly programs, and a VGA monitor shows the CPU's state, registers and current instruction as it executes.

![The CPU view on the monitor: FSM state, datapath registers, all 32 registers and the program listing](images/cpu-view.jpg)

![Demo: Fibonacci in slow mode, then the bubble sort finishing](images/demo.gif)

*Fibonacci in slow mode, then the last passes of the bubble sort.*

ECE241 (Digital Systems) final project, University of Toronto, Fall 2026.

**[Presentation slides (PDF)](slides/rv32i-presentation.pdf)**

> The course asks students not to publish project source code, so this repository is a summary of the project. I'm happy to walk through the design.

## Results

| | |
| --- | --- |
| Maximum clock frequency | 82.8 MHz (the board clock is 50 MHz) |
| Logic used | 1,402 ALMs, 4% of the device |
| Instructions executed | 30 from RV32I, including all six branches, `jal` and `jalr` |
| Verification | 11 self-checking testbenches, 0 errors |

## How the CPU works

It is a multi-cycle design. An 8-state control FSM moves each instruction through fetch, decode, execute, memory and writeback, one instruction at a time.

<img src="images/control-fsm.png" alt="State diagram of the 8-state control FSM" width="420">

| Instruction | Cycles |
| --- | --- |
| Branch | 4 |
| ALU, `jal`, `jalr`, `sw` | 5 |
| `lw` | 7 |

- **Why multi-cycle:** only one instruction is in flight, so there are no hazards to handle. The CPU can also be stepped one state at a time with a push button while the screen shows that state.
- **Why there are wait states:** the FPGA's block RAM takes one clock to return data, so instruction fetches and loads each wait one extra state.
- **Not executed:** `lui`, `auipc`, byte and halfword memory operations, and CSR instructions.

## Programs

Written in RISC-V assembly, assembled with [RARS](https://github.com/TheThirdOne/rars) and selected with the board's switches.

| Fibonacci | ALU explorer | Bubble sort |
| --- | --- | --- |
| ![Fibonacci output](images/fibonacci.jpg) | ![ALU explorer output](images/alu-explorer.jpg) | ![Bubble sort output](images/bubble-sort.jpg) |
| 24 terms, then halts | 8 operations on operands set by the switches | Sorts 6 numbers and redraws after each pass |

## Verification

Each testbench drives inputs, compares outputs with expected values and prints an error count. They cover single modules (ALU, register file, immediate generator, decoder, control FSM), the full core, branches and jumps, each of the three programs, and the whole system including the display.

## Credits

- **CPU core and assembly programs:** Julien Gaius. The core is the ALU, register file, immediate generator, decoder, branch comparator, control FSM and datapath.
- **Board platform, display and testbenches:** Julien Gaius. The VGA adapter is provided by the course.
- **Project partner:** Jason Cheng.

## Next steps

- A 5-stage pipeline with forwarding, stalls and branch flushing
- The rest of RV32I, so compiled C programs can run
- Constrained-random testing against a reference simulator
