# combine.py: build the one hex file imem loads (256 words), with each program at its start address.
import os
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "programs")
# usage: python tools/combine.py   ->  writes programs/programs.hex
# Unused words are filled with nop (addi x0, x0, 0 = 00000013).
PROGRAMS = [("fib_loop.hex", 0x000), ("alu_explorer.hex", 0x100), ("sort.hex", 0x200)]
mem = ["00000013"] * 256
for name, base in PROGRAMS:
    words = [l.strip() for l in open(os.path.join(HERE, name)) if l.strip()]
    start = base // 4
    if len(words) > 64: raise SystemExit(f"{name}: {len(words)} words, max 64")
    mem[start:start + len(words)] = words
    print(f"{name:18s} at 0x{base:03x}: {len(words)} instructions")
open(os.path.join(HERE, "programs.hex"), "w").write("".join(w + "\n" for w in mem))
