# RV32I RISC-V Processor on the DE1-SoC

A 32-bit RISC-V (RV32I) processor written from scratch in Verilog for the Intel Cyclone V FPGA on the Terasic DE1-SoC board. The core is a multi-cycle design: an 8-state control FSM drives a datapath through fetch, decode, execute, memory and writeback. Three demo programs written in RISC-V assembly sit in on-chip block RAM together, the switches choose which one runs, and a VGA monitor shows a live view of the CPU's internals next to each program's output.

Built for ECE241 (Digital Systems) at the University of Toronto, Fall 2026, with teammate Jason Cheng.

## Results

Running on the DE1-SoC (Quartus Prime Lite 18.1, Cyclone V 5CSEMA5F31C6):

- **Fmax 82.8 MHz** (the board clock is 50 MHz)
- **1,402 ALMs (4% of the device)**, about 1.23 Mbit of block memory (30%), most of it the VGA frame buffer and display ROMs
- All three programs run on the board in single-step, slow and full-speed modes
- 11 self-checking testbenches, 0 errors

## The core

Supported instructions: all RV32I register-register and register-immediate ALU operations (`add sub sll slt sltu xor srl sra or and` and their immediate forms), `lw` and `sw`, all six conditional branches, `jal`, `jalr`, and `ebreak` as a halt. `lui` and `auipc` are decoded and their immediates are generated, but they are not executed.

| Module | File | What it does |
| --- | --- | --- |
| ALU | `rtl/alu.v` | All 10 RV32I operations, selected by `{instr[30], funct3}` |
| Register file | `rtl/regfile.v` | 32 × 32-bit, 2 read ports, 1 synchronous write port, x0 hard-wired to zero |
| Decoder | `rtl/decoder.v` | Fixed field slices (rd, rs1, rs2, funct3) and one flag per opcode class |
| Immediate generator | `rtl/immgen.v` | One case per immediate format (I, S, B, U, J); the only module that knows where immediate bits live |
| Branch comparator | `rtl/branch_cmp.v` | beq, bne, blt, bge, bltu, bgeu from funct3 |
| Control FSM | `rtl/control.v` | 8 states (FETCH, FETCH_WAIT, DECODE, EXECUTE, MEM, MEM_WAIT, WRITEBACK, HALT); uses only the class flags, never raw instruction bits |
| Datapath | `rtl/datapath.v` | PC, IR, A, B, ALUOut, MDR; ALU-source, writeback and next-PC muxes; reset vector input |
| CPU | `rtl/cpu.v` | Control FSM + datapath, with a clock enable so the whole CPU can be single-stepped |

### Multi-cycle timing

| Instruction | States | Cycles |
| --- | --- | --- |
| ALU (R/I-type) | FETCH → FETCH_WAIT → DECODE → EXECUTE → WRITEBACK | 5 |
| `lw` | FETCH → FETCH_WAIT → DECODE → EXECUTE → MEM → MEM_WAIT → WRITEBACK | 7 |
| `sw` | FETCH → FETCH_WAIT → DECODE → EXECUTE → MEM | 5 |
| Branch | FETCH → FETCH_WAIT → DECODE → EXECUTE (PC updated here) | 4 |
| `jal` / `jalr` | FETCH → FETCH_WAIT → DECODE → EXECUTE → WRITEBACK (link written, PC jumps) | 5 |
| `ebreak` | … → EXECUTE → HALT (until reset) | n/a |

The WAIT states exist because Cyclone V block RAM has a one-cycle synchronous read.

## The system

| Part | File | What it does |
| --- | --- | --- |
| Instruction memory | `rtl/imem.v` | 256 words; loads the three programs with `$readmemh` at 0x000, 0x100 and 0x200 |
| Data memory | `rtl/dmem.v` | 256 words of RAM, one-cycle read |
| Memory-mapped I/O | `rtl/mmio.v` | Address decoder routing loads and stores to RAM, the switches, the KEY2 counter or display RAM |
| Display RAM | `rtl/disp_ram.v` | 64 words the programs write to; dual-port so the display can read while the CPU writes; cleared on reset |
| Display controller | `rtl/display_ctrl.v` | Text-mode character map: 40 × 30 cells, each cell either fixed text or a live value from the CPU |
| Board controls | `rtl/step_ctrl.v`, `key_pulse.v`, `op_counter.v`, `view_toggle.v` | Step / slow / fast clock enable, debounced key pulses, KEY2 operation counter, KEY3 view toggle |
| Top level | `rtl/riscv_system.v`, `rtl/riscv_top.v` | Wiring, HEX and LED outputs, VGA adapter |

### Memory map

| Address | What |
| --- | --- |
| 0x000–0x3FF | Data RAM |
| 0x400 | Operand A (SW5–3) |
| 0x404 | Operand B (SW2–0) |
| 0x408 | KEY2 press count |
| 0x800–0x8FF | Display RAM |

Programs keep 0x400 in x31 and reach the display as `1024(x31)`, since a 12-bit signed immediate cannot encode 0x800.

### Board controls

| Control | Function |
| --- | --- |
| KEY0 | Reset (restarts the program chosen by SW8–7; clears display RAM) |
| KEY1 | Step one FSM state (when SW9 and SW6 are down) |
| KEY2 | Next ALU operation (ALU explorer) |
| KEY3 | Toggle CPU view / program view |
| SW9 | Slow run, about one state every 0.1 s |
| SW8–7 | Program select: 00 Fibonacci, 01 ALU explorer, 10 bubble sort |
| SW6 | Full speed, 50 MHz |
| SW5–3, SW2–0 | Operands A and B for the ALU explorer |
| HEX5–0 | Current instruction (IR, low 24 bits) |
| LEDR9–7 / LEDR6–0 | FSM state / instruction number (PC ÷ 4) |

### Display

The monitor shows one of two views, switched with KEY3:

- **CPU view:** all 8 FSM states with the current one highlighted, PC, IR, A, B, ALUOut, MDR, all 32 registers (the destination register in yellow), branch taken / not taken, and a 7-line program listing with the current instruction marked.
- **Program view:** what the program wrote to display RAM, laid out per program.

The display works like VGA text mode: a ROM holds a grid of cells, each with a foreground colour, background colour, a kind and a payload. The kind says whether the cell is a fixed character or a live value (a register digit, a state box, an ALU symbol, a result bit, a sort bar), and the hardware fills the live values in as the screen is drawn.

## Programs

| SW8–7 | Program | Address | Words | What it shows |
| --- | --- | --- | --- | --- |
| 00 | `programs/fib_loop.s` | 0x000 | 13 | 24 Fibonacci terms (1 … 46,368) from a 7-instruction loop, then halts |
| 01 | `programs/alu_explorer.s` | 0x100 | 38 | Live ALU: operands from the switches, KEY2 picks one of 8 operations (add sub and or xor sll srl slt) through a `beq` chain; runs forever |
| 10 | `programs/sort.s` | 0x200 | 47 | Bubble sort of 6 numbers in data RAM with nested loops; redraws after every pass, with a software pause called through `jal`/`jalr`; then halts |

Between them the programs use five of the six RV32I encoding formats (R, I, S, B, J).

### From assembly to the board

```
prog.s ──RARS──► prog.hex ──$readmemh──► imem  (machine code)
   └────RARS──► prog_listing.txt ──tools/gen_data.py──► listing.hex  (on-screen listing only)
```

1. Write the program in `programs/<name>.s`.
2. Assemble it in [RARS](https://github.com/TheThirdOne/rars) (version 1.6).
3. File → Dump Memory, segment `.text`:
   - format **Hexadecimal Text** → `programs/<name>.hex`
   - format **Text/Data Segment Window** → `programs/<name>_listing.txt`
4. Copy the `.hex` files into `quartus/`, run `python tools/gen_data.py programs quartus`, and recompile.

No Python touches the machine code. The three Python files only produce display data:

| Script | Writes | What it is |
| --- | --- | --- |
| `tools/gen_screens.py` | `screens.hex` | The layout of the 8 screens (cells, colours, where each live value goes) |
| `tools/gen_data.py` + `tools/font8.py` | `font.hex`, `listing.hex`, `black_320_9.mif` | The 5×7 font (HD44780 style), the program listing as screen text, and the VGA adapter's blank background |

`gen_data.py` checks every machine word in each listing against the `.hex` file the CPU loads, so the listing on screen cannot disagree with the code that runs.

## Verification

Every module has a self-checking testbench: it drives inputs, compares every output against an expected value and prints a final error count. Nothing relies on reading waveforms by eye.

| Testbench | What it checks |
| --- | --- |
| `tb_alu` | Signed vs. unsigned compare, arithmetic vs. logical right shift, shift amounts 0 / 31 / 32, the default case |
| `tb_regfile` | x0 always reads 0, no write without write-enable, all 31 writable registers with distinct patterns |
| `tb_immgen` | Hand-encoded instructions for every immediate format, including negative offsets |
| `tb_decoder` | Every class flag; bit 30 only matters for I-type shift-right; `sra` vs `srl` |
| `tb_control` | State and every control signal on every cycle for each instruction class, taken and not-taken branches, `jal`, `jalr`, clock-enable freeze, HALT |
| `tb_cpu` | Full core with one-cycle memories running Fibonacci |
| `tb_branch` | All six branches taken and not taken, `jal`/`jalr` call and return, a second program from a different reset vector |
| `tb_fib_loop` | Every display word of the Fibonacci program |
| `tb_alu_explorer` | 16 cases across all 8 operations, negative results, shifts, signed compare and the KEY2 count wrapping |
| `tb_sort` | Each picture the sort draws, and the sorted array left in RAM |
| `tb_display` | The whole system with the display: each program's screen output, and that display writes never leak into RAM |

**ModelSim**, from the repo root: `do sim/run_everything.do`, or one testbench at a time with `do sim/run_<name>.do`.
**Icarus Verilog**, any OS: `./sim/run_all.sh`.

## Repository layout

```
rtl/            synthesizable Verilog (Verilog-2001)
rtl/vga_adapter/  ECE241 course VGA adapter
tb/             self-checking testbenches
sim/            ModelSim .do scripts and an Icarus runner
programs/       demo programs: .s source, RARS .hex and listing dumps
programs/test/  test programs used by tb_cpu and tb_branch
tools/          display data generators (Python 3)
quartus/        Quartus Prime Lite 18.1 project and the data files it loads
```

## Next steps

- `lui` / `auipc`: a mux on ALU input A (0 or PC) and a writeback path; the decode and immediate work is already done
- `mul` (M extension)
- Loading programs over UART instead of recompiling
- A hardware disassembler for the on-screen listing, so no listing file is needed
- A 5-stage pipeline, and a UVM verification environment

## Credits

Julien Gaius: CPU core (datapath, control, decoder, ALU, register file, branching, HALT), the three demo programs and the display layout. Jason Cheng: board platform (memories, memory-mapped I/O, step control, keys, HEX, VGA integration). The VGA adapter in `rtl/vga_adapter/` is provided by the ECE241 course. Testbenches and parts of the display tooling were developed with AI assistance.

## References

- [The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA](https://riscv.org/technical/specifications/)
- [RARS: RISC-V Assembler and Runtime Simulator](https://github.com/TheThirdOne/rars)

### Display tool references

The Python scripts in `tools/` only produce display data; each follows a documented format or design:

- **`gen_screens.py` (screen layout):** modelled on IBM VGA text mode, where each screen cell is a character code plus an attribute byte holding a 4-bit foreground and a background colour, and the hardware looks up the font as it draws. See [VGA Text Mode (OSDev Wiki)](https://wiki.osdev.org/VGA_Text_Mode) and [FreeVGA: VGA Text Mode Operation](https://web.stanford.edu/class/cs140/projects/pintos/specs/freevga/vga/vgatext.htm). Our cell word extends that attribute with a 4-bit `kind` field so a cell can show a live CPU value instead of a fixed character.
- **`font8.py` (font):** 5×7 glyphs in the style of the character generator ROM table in the [Hitachi HD44780U datasheet](https://www.ele.uri.edu/courses/bme360/HD44780.pdf).
- **`gen_data.py` (listing and background):** reads the RARS "Text/Data Segment Window" dump; writes `$readmemh` hex files (IEEE 1364 Verilog) and the VGA adapter's background as an Intel [Memory Initialization File (.mif)](https://resources.altera.com/quartushelp/18.0/reference/glossary/def_mif.htm).

### Program references

The three programs were written for this project from standard patterns:

- **Fibonacci:** the iterative Fibonacci loop, as in [UC Berkeley CS61C Lab 3: RISC-V Assembly](https://inst.eecs.berkeley.edu/~cs61c/fa22/labs/lab03/). Ours stores each term to display RAM instead of printing it.
- **ALU explorer:** an original program. The operation select compiles a `switch` as a chain of `beq` tests, one of the two standard methods (the other is a jump address table) in Patterson & Hennessy, *Computer Organization and Design, RISC-V Edition*, §2.7.
- **Bubble sort:** Patterson & Hennessy, *Computer Organization and Design, RISC-V Edition*, §2.13 "A C Sort Example to Put It All Together". Ours uses 32-bit `lw`/`sw`, swaps inline, shortens each pass, and keeps the book's `jal`/`jalr x0, 0(rd)` call and return for the pause routine.
