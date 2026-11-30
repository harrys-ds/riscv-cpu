`timescale 1ns/1ps
module control_tb;
    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg        funct7_5;
    wire       reg_write, alu_a_sel, alu_src, mem_write, branch, jump, jalr;
    wire [1:0] result_src;
    wire [3:0] alu_ctrl;
    integer errors = 0;

    control dut (.opcode(opcode), .funct3(funct3), .funct7_5(funct7_5),
                 .reg_write(reg_write), .alu_a_sel(alu_a_sel), .alu_src(alu_src),
                 .mem_write(mem_write), .result_src(result_src), .branch(branch),
                 .jump(jump), .jalr(jalr), .alu_ctrl(alu_ctrl));

    // order: reg_write, alu_a_sel, alu_src, mem_write, result_src[1:0], branch, jump, jalr, alu_ctrl[3:0]
    wire [12:0] actual = {reg_write, alu_a_sel, alu_src, mem_write, result_src,
                          branch, jump, jalr, alu_ctrl};

    task check(input [6:0] op, input [2:0] f3, input f7, input [12:0] expected);
        begin
            opcode = op; funct3 = f3; funct7_5 = f7; #1;
            if (actual !== expected) begin
                $display("FAIL: op=%b f3=%b f7=%b -> got %b, expected %b", op, f3, f7, actual, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        //                               rw a  s  mw rs br j  jr alu
        check(7'b0110011, 3'b000, 0, 13'b1_0_0_0_00_0_0_0_0000);   // add
        check(7'b0110011, 3'b000, 1, 13'b1_0_0_0_00_0_0_0_1000);   // sub
        check(7'b0110011, 3'b101, 1, 13'b1_0_0_0_00_0_0_0_1101);   // sra
        check(7'b0010011, 3'b000, 1, 13'b1_0_1_0_00_0_0_0_0000);   // addi (negative imm, bit30=1) -> still ADD
        check(7'b0010011, 3'b101, 1, 13'b1_0_1_0_00_0_0_0_1101);   // srai
        check(7'b0000011, 3'b010, 0, 13'b1_0_1_0_01_0_0_0_0000);   // lw
        check(7'b0100011, 3'b010, 0, 13'b0_0_1_1_00_0_0_0_0000);   // sw
        check(7'b1100011, 3'b000, 0, 13'b0_0_0_0_00_1_0_0_1000);   // beq  -> SUB
        check(7'b1100011, 3'b110, 0, 13'b0_0_0_0_00_1_0_0_0011);   // bltu -> SLTU
        check(7'b1101111, 3'b000, 0, 13'b1_0_0_0_10_0_1_0_0000);   // jal
        check(7'b1100111, 3'b000, 0, 13'b1_0_1_0_10_0_0_1_0000);   // jalr
        check(7'b0110111, 3'b000, 0, 13'b1_0_0_0_11_0_0_0_0000);   // lui
        check(7'b0010111, 3'b000, 0, 13'b1_1_1_0_00_0_0_0_0000);   // auipc
        check(7'b1111111, 3'b000, 0, 13'b0_0_0_0_00_0_0_0_0000);   // invalid opcode -> nothing

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule