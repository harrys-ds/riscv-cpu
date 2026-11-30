`timescale 1ns/1ps
module alu_tb;
    reg  [31:0] a, b;
    reg  [3:0]  alu_ctrl;
    wire [31:0] result;
    wire        zero;
    integer errors = 0;

    alu dut (.a(a), .b(b), .alu_ctrl(alu_ctrl), .result(result), .zero(zero));

    task check(input [3:0] op, input [31:0] x, input [31:0] y, input [31:0] expected);
        begin
            alu_ctrl = op; a = x; b = y;
            #1;
            if (result !== expected) begin
                $display("FAIL: op=%b a=%h b=%h -> got %h, expected %h", op, x, y, result, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("alu_tb.vcd");
        $dumpvars(0, alu_tb);

        check(4'b0000, 32'd5,         32'd7,         32'd12);         // ADD
        check(4'b0000, 32'hFFFFFFFF,  32'd1,         32'd0);          // ADD wraps around
        check(4'b1000, 32'd10,        32'd3,         32'd7);          // SUB
        check(4'b1000, 32'd3,         32'd10,        32'hFFFFFFF9);   // SUB -> -7
        check(4'b0001, 32'd1,         32'd4,         32'd16);         // SLL
        check(4'b0010, 32'hFFFFFFFF,  32'd1,         32'd1);          // SLT: -1 < 1
        check(4'b0011, 32'hFFFFFFFF,  32'd1,         32'd0);          // SLTU: huge > 1
        check(4'b0100, 32'hF0F0F0F0,  32'hFFFF0000,  32'h0F0FF0F0);   // XOR
        check(4'b0101, 32'h80000000,  32'd4,         32'h08000000);   // SRL fills 0s
        check(4'b1101, 32'h80000000,  32'd4,         32'hF8000000);   // SRA keeps sign
        check(4'b0110, 32'h0000FF00,  32'h000000FF,  32'h0000FFFF);   // OR
        check(4'b0111, 32'h00000F0F,  32'h000000FF,  32'h0000000F);   // AND

        // zero flag
        alu_ctrl = 4'b1000; a = 32'd5; b = 32'd5; #1;
        if (zero !== 1'b1) begin
            $display("FAIL: zero flag not set for 5 - 5");
            errors = errors + 1;
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule