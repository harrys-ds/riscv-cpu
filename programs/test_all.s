# test_all.s - self-checking test for every RV32I instruction the CPU supports
#
# Each test: put the test number in t3, compute a result into t0,
# put the expected value in t1, and jump to fail if they differ.
#
# At the end:  a0 = 1  -> every test passed
#              a0 = -1 -> a test failed, a1 = number of the failing test

        li   s0, 7              # operand A =  7
        li   s1, -3             # operand B = -3 (0xFFFFFFFD)
        li   s2, 2              # shift amount

# ---------------- R-type ----------------
        li   t3, 1              # add
        add  t0, s0, s1
        li   t1, 4
        bne  t0, t1, fail

        li   t3, 2              # sub
        sub  t0, s0, s1
        li   t1, 10
        bne  t0, t1, fail

        li   t3, 3              # and
        and  t0, s0, s1
        li   t1, 5
        bne  t0, t1, fail

        li   t3, 4              # or
        or   t0, s0, s1
        li   t1, -1
        bne  t0, t1, fail

        li   t3, 5              # xor
        xor  t0, s0, s1
        li   t1, -6
        bne  t0, t1, fail

        li   t3, 6              # sll
        sll  t0, s0, s2
        li   t1, 28
        bne  t0, t1, fail

        li   t3, 7              # srl: 0xFFFFFFFD >> 2 = 0x3FFFFFFF
        srl  t0, s1, s2
        lui  t1, 0x40000
        addi t1, t1, -1
        bne  t0, t1, fail

        li   t3, 8              # sra: -3 >> 2 = -1
        sra  t0, s1, s2
        li   t1, -1
        bne  t0, t1, fail

        li   t3, 9              # slt: -3 < 7
        slt  t0, s1, s0
        li   t1, 1
        bne  t0, t1, fail

        li   t3, 10             # sltu: 0xFFFFFFFD < 7 is false
        sltu t0, s1, s0
        li   t1, 0
        bne  t0, t1, fail

# ---------------- I-type ALU ----------------
        li   t3, 11             # addi
        addi t0, s0, -10
        li   t1, -3
        bne  t0, t1, fail

        li   t3, 12             # andi
        andi t0, s1, 15
        li   t1, 13
        bne  t0, t1, fail

        li   t3, 13             # ori
        ori  t0, s0, 16
        li   t1, 23
        bne  t0, t1, fail

        li   t3, 14             # xori with -1 = bitwise NOT
        xori t0, s0, -1
        li   t1, -8
        bne  t0, t1, fail

        li   t3, 15             # slti
        slti t0, s1, 0
        li   t1, 1
        bne  t0, t1, fail

        li   t3, 16             # sltiu
        sltiu t0, s0, 8
        li   t1, 1
        bne  t0, t1, fail

        li   t3, 17             # slli
        slli t0, s0, 4
        li   t1, 112
        bne  t0, t1, fail

        li   t3, 18             # srli
        srli t0, s1, 28
        li   t1, 15
        bne  t0, t1, fail

        li   t3, 19             # srai
        srai t0, s1, 1
        li   t1, -2
        bne  t0, t1, fail

# ---------------- U-type ----------------
        li   t3, 20             # lui 1 = 4096
        lui  t0, 1
        li   t1, 2047
        add  t1, t1, t1
        addi t1, t1, 2
        bne  t0, t1, fail

        li   t3, 21             # auipc: two in a row are 4 apart
        auipc t0, 0
        auipc t2, 0
        sub  t0, t2, t0
        li   t1, 4
        bne  t0, t1, fail

# ---------------- loads / stores ----------------
        li   t3, 22             # sw / lw
        sw   s1, 64(x0)
        lw   t0, 64(x0)
        li   t1, -3
        bne  t0, t1, fail

        li   t3, 23             # sb / lbu
        li   s3, 171            # 0xAB
        sb   s3, 72(x0)
        lbu  t0, 72(x0)
        li   t1, 171
        bne  t0, t1, fail

        li   t3, 24             # lb sign-extends 0xAB
        lb   t0, 72(x0)
        li   t1, -85
        bne  t0, t1, fail

        li   t3, 25             # sh / lhu
        li   s4, -2             # low half = 0xFFFE
        sh   s4, 76(x0)
        lhu  t0, 76(x0)
        lui  t1, 0x10
        addi t1, t1, -2         # 0xFFFE
        bne  t0, t1, fail

        li   t3, 26             # lh sign-extends 0xFFFE
        lh   t0, 76(x0)
        li   t1, -2
        bne  t0, t1, fail

        li   t3, 27             # sb into byte 1 of a word
        sb   s3, 81(x0)
        lw   t0, 80(x0)
        lui  t1, 0xB
        addi t1, t1, -1280      # 0xAB00
        bne  t0, t1, fail

# ---------------- branches (not-taken AND taken) ----------------
        li   t3, 28             # beq
        beq  s0, s1, fail
        beq  s0, s0, ok28
        j    fail
ok28:
        li   t3, 29             # bne
        bne  s0, s0, fail
        bne  s0, s1, ok29
        j    fail
ok29:
        li   t3, 30             # blt (signed)
        blt  s0, s1, fail
        blt  s1, s0, ok30
        j    fail
ok30:
        li   t3, 31             # bge (signed, incl. equal)
        bge  s1, s0, fail
        bge  s0, s0, ok31
        j    fail
ok31:
        li   t3, 32             # bltu (unsigned)
        bltu s1, s0, fail
        bltu s0, s1, ok32
        j    fail
ok32:
        li   t3, 33             # bgeu (unsigned)
        bgeu s0, s1, fail
        bgeu s1, s0, ok33
        j    fail
ok33:

# ---------------- jumps ----------------
        li   t3, 34             # jal + ret (function call)
        li   t0, 0
        jal  ra, func
        li   t1, 42
        bne  t0, t1, fail

        li   t3, 35             # jal saves the right return address
        auipc t2, 0
        jal  ra, func
        sub  t0, ra, t2
        li   t1, 8
        bne  t0, t1, fail

        li   t3, 36             # jalr with an offset
        auipc t2, 0
        jalr ra, t2, 12         # jump to auipc + 12
        j    fail               # must be skipped
        sub  t0, ra, t2         # ra = auipc + 8
        li   t1, 8
        bne  t0, t1, fail

# ---------------- x0 ----------------
        li   t3, 37             # writes to x0 are ignored
        addi x0, s0, 1
        sub  t1, s0, s0         # t1 = 0 without using x0
        add  t0, x0, x0
        bne  t0, t1, fail

# ---------------- results ----------------
pass:
        li   a0, 1
        j    done
fail:
        li   a0, -1
        mv   a1, t3
done:
        j    done

func:
        li   t0, 42
        ret
