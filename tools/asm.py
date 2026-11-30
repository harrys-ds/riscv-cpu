#!/usr/bin/env python3
"""asm.py - a tiny RV32I assembler.

Turns a RISC-V assembly file (.s) into a hex file that $readmemh can load.

Usage:
    python tools/asm.py programs/sum.s programs/sum.hex
"""
import re
import sys

# ---------------------------------------------------------------- registers
ABI_NAMES = ["zero", "ra", "sp", "gp", "tp", "t0", "t1", "t2",
             "s0", "s1", "a0", "a1", "a2", "a3", "a4", "a5",
             "a6", "a7", "s2", "s3", "s4", "s5", "s6", "s7",
             "s8", "s9", "s10", "s11", "t3", "t4", "t5", "t6"]


def reg(name):
    """'x5', 't0', 'sp' -> register number."""
    name = name.strip().lower()
    if name == "fp":
        return 8
    if name in ABI_NAMES:
        return ABI_NAMES.index(name)
    m = re.fullmatch(r"x(\d+)", name)
    if m and int(m.group(1)) < 32:
        return int(m.group(1))
    raise ValueError(f"unknown register '{name}'")


def num(text):
    """'10', '-5', '0x1F' -> int."""
    return int(text.strip(), 0)


def check_signed(value, bits, what):
    lo, hi = -(1 << (bits - 1)), (1 << (bits - 1)) - 1
    if not lo <= value <= hi:
        raise ValueError(f"{what} {value} doesn't fit in {bits} signed bits")


# ------------------------------------------------------------ opcode tables
OP_R, OP_IMM, OP_LOAD, OP_STORE = 0b0110011, 0b0010011, 0b0000011, 0b0100011
OP_BRANCH, OP_JAL, OP_JALR = 0b1100011, 0b1101111, 0b1100111
OP_LUI, OP_AUIPC = 0b0110111, 0b0010111

R_OPS = {  # name: (funct7, funct3)
    "add": (0x00, 0), "sub": (0x20, 0), "sll": (0x00, 1), "slt": (0x00, 2),
    "sltu": (0x00, 3), "xor": (0x00, 4), "srl": (0x00, 5), "sra": (0x20, 5),
    "or": (0x00, 6), "and": (0x00, 7),
}
I_OPS = {"addi": 0, "slti": 2, "sltiu": 3, "xori": 4, "ori": 6, "andi": 7}
SHIFT_OPS = {"slli": (0x00, 1), "srli": (0x00, 5), "srai": (0x20, 5)}
LOAD_OPS = {"lb": 0, "lh": 1, "lw": 2, "lbu": 4, "lhu": 5}
STORE_OPS = {"sb": 0, "sh": 1, "sw": 2}
BRANCH_OPS = {"beq": 0, "bne": 1, "blt": 4, "bge": 5, "bltu": 6, "bgeu": 7}


# -------------------------------------------------------- format encoders
def enc_r(f7, rs2, rs1, f3, rd):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | OP_R


def enc_i(imm, rs1, f3, rd, op):
    check_signed(imm, 12, "immediate")
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_s(imm, rs2, rs1, f3):
    check_signed(imm, 12, "offset")
    imm &= 0xFFF
    return ((imm >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) \
        | ((imm & 0x1F) << 7) | OP_STORE


def enc_b(imm, rs2, rs1, f3):
    check_signed(imm, 13, "branch offset")
    if imm % 2:
        raise ValueError("branch offset must be even")
    imm &= 0x1FFF
    return (((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) \
        | (rs2 << 20) | (rs1 << 15) | (f3 << 12) \
        | (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | OP_BRANCH


def enc_u(imm, rd, op):
    if not 0 <= imm <= 0xFFFFF:
        raise ValueError(f"upper immediate {imm} doesn't fit in 20 bits")
    return (imm << 12) | (rd << 7) | op


def enc_j(imm, rd):
    check_signed(imm, 21, "jump offset")
    if imm % 2:
        raise ValueError("jump offset must be even")
    imm &= 0x1FFFFF
    return (((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) \
        | (((imm >> 11) & 1) << 20) | (((imm >> 12) & 0xFF) << 12) \
        | (rd << 7) | OP_JAL


# ------------------------------------------------------------- helpers
def mem_operand(text):
    """'8(x1)' -> (8, 1)"""
    m = re.fullmatch(r"\s*(-?\w*)\s*\(\s*(\w+)\s*\)\s*", text)
    if not m:
        raise ValueError(f"expected offset(reg), got '{text}'")
    offset = num(m.group(1)) if m.group(1) else 0
    return offset, reg(m.group(2))


def target(text, labels, pc):
    """A label or a number -> offset from the current PC."""
    text = text.strip()
    if text in labels:
        return labels[text] - pc
    return num(text)


def expand_pseudo(mn, ops):
    """Turn pseudo-instructions into real ones (always exactly one)."""
    if mn == "nop":
        return "addi", ["x0", "x0", "0"]
    if mn == "mv":
        return "addi", [ops[0], ops[1], "0"]
    if mn == "li":
        return "addi", [ops[0], "x0", ops[1]]      # 12-bit values only
    if mn == "j":
        return "jal", ["x0", ops[0]]
    if mn == "ret":
        return "jalr", ["x0", "0(ra)"]
    if mn == "jal" and len(ops) == 1:
        return "jal", ["ra", ops[0]]
    return mn, ops


def encode(mn, ops, labels, pc):
    mn, ops = expand_pseudo(mn, ops)

    if mn in R_OPS:
        f7, f3 = R_OPS[mn]
        return enc_r(f7, reg(ops[2]), reg(ops[1]), f3, reg(ops[0]))
    if mn in I_OPS:
        return enc_i(num(ops[2]), reg(ops[1]), I_OPS[mn], reg(ops[0]), OP_IMM)
    if mn in SHIFT_OPS:
        f7, f3 = SHIFT_OPS[mn]
        shamt = num(ops[2])
        if not 0 <= shamt <= 31:
            raise ValueError(f"shift amount {shamt} must be 0-31")
        return enc_i((f7 << 5) | shamt, reg(ops[1]), f3, reg(ops[0]), OP_IMM)
    if mn in LOAD_OPS:
        offset, rs1 = mem_operand(ops[1])
        return enc_i(offset, rs1, LOAD_OPS[mn], reg(ops[0]), OP_LOAD)
    if mn in STORE_OPS:
        offset, rs1 = mem_operand(ops[1])
        return enc_s(offset, reg(ops[0]), rs1, STORE_OPS[mn])
    if mn in BRANCH_OPS:
        return enc_b(target(ops[2], labels, pc), reg(ops[1]), reg(ops[0]),
                     BRANCH_OPS[mn])
    if mn == "lui":
        return enc_u(num(ops[1]), reg(ops[0]), OP_LUI)
    if mn == "auipc":
        return enc_u(num(ops[1]), reg(ops[0]), OP_AUIPC)
    if mn == "jal":
        return enc_j(target(ops[1], labels, pc), reg(ops[0]))
    if mn == "jalr":
        if len(ops) == 2:                           # jalr rd, off(rs1)
            offset, rs1 = mem_operand(ops[1])
        else:                                       # jalr rd, rs1, off
            offset, rs1 = num(ops[2]), reg(ops[1])
        return enc_i(offset, rs1, 0, reg(ops[0]), OP_JALR)
    raise ValueError(f"unknown instruction '{mn}'")


# ----------------------------------------------------------- the assembler
def parse(lines):
    """Pass 1: strip comments, find labels, give each instruction an address."""
    labels, instrs = {}, []
    for lineno, raw in enumerate(lines, 1):
        line = re.split(r"#|//", raw)[0].strip()
        while ":" in line:                          # one or more labels
            label, line = line.split(":", 1)
            label, line = label.strip(), line.strip()
            if label in labels:
                raise ValueError(f"line {lineno}: label '{label}' defined twice")
            labels[label] = 4 * len(instrs)
        if line:
            instrs.append((lineno, line))
    return labels, instrs


def assemble(lines):
    labels, instrs = parse(lines)
    output = []
    for index, (lineno, line) in enumerate(instrs):  # pass 2: encode
        pc = 4 * index
        parts = line.split(None, 1)
        mn = parts[0].lower()
        ops = [o.strip() for o in parts[1].split(",")] if len(parts) > 1 else []
        try:
            word = encode(mn, ops, labels, pc)
        except (ValueError, IndexError) as err:
            raise SystemExit(f"error on line {lineno} ('{line}'): {err}")
        output.append(f"{word:08X}  // 0x{pc:02X}: {line}")
    return output


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: python tools/asm.py input.s output.hex")
    with open(sys.argv[1]) as f:
        hex_lines = assemble(f.readlines())
    with open(sys.argv[2], "w") as f:
        f.write("\n".join(hex_lines) + "\n")
    print(f"assembled {len(hex_lines)} instructions -> {sys.argv[2]}")


if __name__ == "__main__":
    main()
