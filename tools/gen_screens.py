import sys

OUT = sys.argv[1]

COLS, ROWS = 40, 30
BG, PANEL, DIM, STRIPE, MID, TXT, CYAN, GREEN, YEL, ORG, RED = range(11)
TEXT, HEX, HEXD, BIT, OP, LIST, SEL, BAR, MSG = range(9)
PC, IR, A, B, ALU, MDR = 32, 33, 34, 35, 36, 37
MSG_STATUS, MSG_MODE, MSG_BRANCH = 0, 1, 2
NAMES = ["FIBONACCI", "ALU EXPLORER", "BUBBLE SORT", "NO PROGRAM"]


class Screen:
    def __init__(self):
        self.cells = [[(TXT, BG, TEXT, 0) for _ in range(COLS)] for _ in range(ROWS)]

    def cell(self, r, c, fg, kind, payload, bg=None):
        bg = self.cells[r][c][1] if bg is None else bg
        self.cells[r][c] = (fg, bg, kind, payload)

    def fill(self, r0, r1, c0, c1, bg):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                fg, _, kind, p = self.cells[r][c]
                self.cells[r][c] = (fg, bg, kind, p)

    def text(self, r, c, s, fg=TXT):
        for i, ch in enumerate(s):
            self.cell(r, c + i, fg, TEXT, ord(ch))

    def hex(self, r, c, digits, src, fg=TXT, disp=False):
        for i in range(digits):
            self.cell(r, c + i, fg, HEXD if disp else HEX, (src << 3) | (digits - 1 - i))

    def msg(self, r, c, msg_id, length, fg=TXT):
        for i in range(length):
            self.cell(r, c + i, fg, MSG, (msg_id << 8) | i)

    def words(self):
        return [(fg << 20) | (bg << 16) | (kind << 12) | p for row in self.cells for fg, bg, kind, p in row]


def frame(s, title, cpu_view):
    s.fill(0, 2, 0, 39, PANEL)
    s.fill(28, 29, 0, 39, PANEL)
    if cpu_view:
        s.text(1, 1, "CPU", CYAN)
        s.text(1, 5, title)
    else:
        s.text(1, 1, title)
    s.text(28, 1, "PC", MID)
    s.hex(28, 4, 4, PC)
    s.msg(28, 10, MSG_MODE, 4, CYAN)
    s.text(28, 16, "KEY3 VIEW", DIM)
    s.msg(28, 33, MSG_STATUS, 7)


def cpu_view(prog):
    s = Screen()
    frame(s, NAMES[prog], True)
    labels = ["FETCH", "FWAIT", "DECODE", "EXECUTE", "MEM", "MWAIT", "WBACK", "HALT"]
    for k, name in enumerate(labels):
        r, c0 = 4 + 2 * (k // 4), (k % 4) * 10
        label = name.center(9)
        for i, ch in enumerate(label):
            s.cell(r, c0 + i, TXT, SEL, (k << 7) | ord(ch), DIM)
    for r, (l1, v1, l2, v2) in zip((8, 9, 10), (("PC", PC, "IR", IR), ("A", A, "B", B), ("ALU", ALU, "MDR", MDR))):
        s.text(r, 1, l1, CYAN); s.hex(r, 5, 8, v1)
        s.text(r, 21, l2, CYAN); s.hex(r, 25, 8, v2)
    s.msg(11, 1, MSG_BRANCH, 16, GREEN)
    s.text(12, 1, "REGISTERS  LOW 16 BITS", DIM)
    for n in range(32):
        r, c = 13 + n % 8, (n // 8) * 10
        s.text(r, c, f"x{n:02d}", CYAN)
        s.hex(r, c + 4, 4, n)
    for k in range(7):
        r = 21 + k
        if k == 3:
            s.fill(r, r, 0, 39, STRIPE)
            s.text(r, 0, ">", CYAN)
        for c in range(1, 40):
            s.cell(r, c, TXT if k == 3 else MID, LIST, (k << 6) | (c - 1))
    return s


def fib_view():
    s = Screen()
    frame(s, NAMES[0], False)
    s.text(4, 1, "24 TERMS  WORD N = F(N+1)", MID)
    for i in range(8):
        r = 6 + 2 * i
        if i % 2 == 0:
            s.fill(r, r, 0, 39, STRIPE)
        for col, c in enumerate((1, 14, 27)):
            n = col * 8 + i
            s.text(r, c, f"F{n + 1:02d}", CYAN)
            s.hex(r, c + 4, 8, n, YEL if n == 23 else TXT, disp=True)
    return s


def alu_view():
    s = Screen()
    frame(s, NAMES[1], False)
    s.text(4, 1, "OP  KEY2 = NEXT", MID)
    for k, name in enumerate(["ADD", "SUB", "AND", "OR", "XOR", "SLL", "SRL", "SLT"]):
        r, c0 = 6 + 2 * (k // 4), (k % 4) * 10
        for i, ch in enumerate(name.center(9)):
            s.cell(r, c0 + i, TXT, SEL, (1 << 10) | (k << 7) | ord(ch), DIM)
    s.hex(11, 12, 1, 0, disp=True)
    s.cell(11, 18, CYAN, OP, (2 << 3) | 0)
    s.cell(11, 19, CYAN, OP, (2 << 3) | 1)
    s.hex(11, 24, 1, 1, disp=True)
    s.text(13, 9, "A SW5-3", DIM)
    s.text(13, 21, "B SW2-0", DIM)
    s.text(16, 1, "RESULT", MID)
    s.hex(16, 9, 8, 3, YEL, disp=True)
    s.text(19, 1, "BIN", MID)
    for i in range(32):
        s.cell(19, 5 + i + i // 8, YEL, BIT, (3 << 5) | (31 - i))
    s.text(21, 5, "BIT 31 = SIGN", DIM)
    return s


def sort_view():
    s = Screen()
    frame(s, NAMES[2], False)
    for p, (c0, title, sub, colour) in enumerate(((0, "BEFORE", "WORDS 0-5", ORG), (20, "SORTING", "UPDATED EACH PASS", GREEN))):
        s.text(4, c0 + 1, title)
        s.text(5, c0 + 1, sub, DIM)
        for i in range(6):
            word, c = 6 * p + i, c0 + 1 + 3 * i
            for r in range(7, 24):
                s.cell(r, c, colour, BAR, word << 3)
                s.cell(r, c + 1, colour, BAR, word << 3)
            s.hex(25, c, 2, word, disp=True)
    return s


def none_view(cpu):
    s = Screen()
    frame(s, NAMES[3], cpu)
    s.text(14, 7, "NO PROGRAM AT THIS ADDRESS", MID)
    return s


screens = [cpu_view(0), cpu_view(1), cpu_view(2), none_view(True),
           fib_view(), alu_view(), sort_view(), none_view(False)]

rom = []
for s in screens:
    w = s.words()
    for r in range(32):
        rom += w[r * COLS:(r + 1) * COLS] + [0] * 24 if r < ROWS else [0] * 64
open(f"{OUT}/screens.hex", "w").write("\n".join(f"{v:06x}" for v in rom) + "\n")
print(len(rom), "words")
