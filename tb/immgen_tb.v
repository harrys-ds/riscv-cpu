`timescale 1ns/1ps
module immgen_tb;
    reg  [31:0] instr;
    wire [31:0] imm;
    integer errors = 0;

    immgen dut (.instr(instr), .imm(imm));

    task check(input [31:0] in, input [31:0] expected);
        begin
            instr = in; #1;
            if (imm !== expected) begin
                $display("FAIL: instr=%h -> imm=%h, expected %h", in, imm, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        // I-type
        check(32'h00500093, 32'd5);           // addi x1, x0, 5
        check(32'hFFF00093, 32'hFFFFFFFF);    // addi x1, x0, -1
        check(32'h0080A103, 32'd8);           // lw   x2, 8(x1)
        // S-type
        check(32'h0020A623, 32'd12);          // sw   x2, 12(x1)
        check(32'hFE20AE23, 32'hFFFFFFFC);    // sw   x2, -4(x1)
        // B-type
        check(32'h00208463, 32'd8);           // beq  x1, x2, +8
        check(32'hFE208CE3, 32'hFFFFFFF8);    // beq  x1, x2, -8
        // U-type
        check(32'h123452B7, 32'h12345000);    // lui  x5, 0x12345
        // J-type
        check(32'h010000EF, 32'd16);          // jal  x1, +16
        check(32'hFFDFF06F, 32'hFFFFFFFC);    // jal  x0, -4

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule