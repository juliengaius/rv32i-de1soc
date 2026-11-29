# sort.s: bubble sort 6 numbers. Display words 0-5 = before, 6-11 = after.
        addi x31, x0, 1024      # x31 = 0x400, the I/O base
# --- store the unsorted array in data RAM at 0x000-0x014 ---
        addi x1, x0, 42
        sw   x1, 0(x0)
        addi x1, x0, 7
        sw   x1, 4(x0)
        addi x1, x0, 19
        sw   x1, 8(x0)
        addi x1, x0, 3
        sw   x1, 12(x0)
        addi x1, x0, 25
        sw   x1, 16(x0)
        addi x1, x0, 11
        sw   x1, 20(x0)
# --- show the unsorted array on display words 0-5 ---
        addi x10, x0, 0         # x10 = byte offset into the array
        addi x11, x0, 24        # stop after 6 words (6 * 4 bytes)
show1:  lw   x1, 0(x10)         # array[i]
        add  x12, x31, x10      # x12 = 0x400 + offset
        sw   x1, 1024(x12)      # -> 0x800 + offset
        addi x10, x10, 4
        bne  x10, x11, show1
# --- bubble sort ---
        addi x20, x0, 20        # end = offset where this pass stops (shrinks by 4 each pass)
outer:  addi x21, x0, 0         # j = start of the array
inner:  lw   x1, 0(x21)         # x1 = array[j]
        lw   x2, 4(x21)         # x2 = array[j+1]
        bge  x2, x1, noswap     # already in order? skip the swap
        sw   x2, 0(x21)         # swap: smaller one goes first
        sw   x1, 4(x21)
noswap: addi x21, x21, 4        # next pair
        bne  x21, x20, inner    # until j reaches end
        addi x20, x20, -4       # the last element is now in place: stop one earlier
        bne  x20, x0, outer     # until no pairs are left
# --- show the sorted array on display words 6-11 ---
        addi x10, x0, 0
show2:  lw   x1, 0(x10)
        add  x12, x31, x10
        sw   x1, 1048(x12)      # word 6 = 0x800 + 24
        addi x10, x10, 4
        bne  x10, x11, show2
        ebreak
