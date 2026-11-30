# sum.s - add 1 + 2 + ... + 10, store it, then test a few other instructions

        addi x1, x0, 0          # sum = 0
        addi x2, x0, 1          # i = 1
        addi x3, x0, 11         # limit = 11
loop:
        add  x1, x1, x2         # sum += i
        addi x2, x2, 1          # i++
        bne  x2, x3, loop       # keep going until i == 11

        sw   x1, 0(x0)          # mem[0] = sum
        lw   x4, 0(x0)          # x4 = mem[0]
        lui  x5, 0x12345        # x5 = 0x12345000
        jal  x6, skip           # x6 = return address, jump over next line
        addi x7, x0, 99         # skipped
skip:
        addi x8, x0, -5         # x8 = -5
        slt  x9, x8, x0         # x9 = (x8 < 0) = 1
done:
        j    done               # halt
