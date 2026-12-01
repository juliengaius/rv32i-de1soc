import sys, re
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from font8 import G
PROG_DIR, OUT = sys.argv[1], sys.argv[2]
rows = []
for code in range(128):
    c = chr(code)
    g = G.get(c) or (G.get(c.upper()) if c.isalpha() and c != 'x' else None)
    for r in range(8):
        v = 0
        if g and r < 7:
            for k, b in enumerate(g[r]):
                if b == "1": v |= 1 << (6 - k)
        rows.append(v)
open(f"{OUT}/font.hex", "w").write("\n".join(f"{v:02x}" for v in rows) + "\n")

# Listing text comes from RARS: File > Dump Memory, segment .text, format "Text/Data Segment Window".
# Each line there is: address, machine code, basic instruction, source line number, source text.
SEG = re.compile(r"^0x[0-9a-fA-F]{8}\s+0x([0-9a-fA-F]{8})\s+\S+(?: \S+)?\s+\d+\s+(.*)$")

def lines_of(name, base):
    words = [w.strip().upper() for w in open(f"{PROG_DIR}/{name}.hex") if w.strip()]
    out = []
    for raw in open(f"{PROG_DIR}/{name}_listing.txt"):
        m = SEG.match(raw.rstrip())
        if not m: continue
        word, asm = m.group(1).upper(), m.group(2)
        n = len(out)
        assert word == words[n], (name, n, word, words[n])   # listing must match the hex imem loads
        addr = base + 4 * n                                    # RARS assembles each program at 0; add its slot
        asm = asm.split("#")[0].strip()
        asm = re.sub(r"^\w+:\s*", "", asm)
        parts = asm.split(None, 1)
        mn = parts[0].upper()
        ops = re.sub(r"\s+", "", parts[1]) if len(parts) > 1 else ""
        ops = re.sub(r"[a-wyz]", lambda m: m.group(0).upper(), ops)
        out.append((addr, f"{addr & 0xFFFF:04X} {word} {mn:<5}{ops}"))
    assert len(out) == len(words), (name, len(out), len(words))
    return out
progs = {0: "fib_loop", 1: "alu_explorer", 2: "sort"}
rom = [0] * (4 * 64 * 64)
for p, f in progs.items():
    for addr, text in lines_of(f, p * 256):
        idx = (addr - p * 256) // 4
        assert 0 <= idx < 64, (f, addr)
        for col, ch in enumerate(text[:64]):
            rom[(p << 12) | (idx << 6) | col] = ord(ch)
open(f"{OUT}/listing.hex", "w").write("\n".join(f"{v:02x}" for v in rom) + "\n")
with open(f"{OUT}/black_320_9.mif", "w") as f:
    f.write("WIDTH=9;\nDEPTH=76800;\nADDRESS_RADIX=UNS;\nDATA_RADIX=HEX;\nCONTENT BEGIN\n\t[0..76799] : 000;\nEND;\n")
for p, f in progs.items():
    for a, t in lines_of(f, p * 256)[:3]: print(p, t)
print(max(len(t) for p, f in progs.items() for a, t in lines_of(f, 256 * p)))
