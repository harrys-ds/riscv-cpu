`timescale 1ns/1ps
module regfile_tb;
    reg         clk = 0;
    reg         we;
    reg  [4:0]  rs1, rs2, rd;
    reg  [31:0] wdata;
    wire [31:0] rdata1, rdata2;
    integer errors = 0;

    regfile dut (.clk(clk), .we(we), .rs1(rs1), .rs2(rs2), .rd(rd),
                 .wdata(wdata), .rdata1(rdata1), .rdata2(rdata2));

    always #5 clk = ~clk;   // 10 ns clock period

    task write_reg(input [4:0] r, input [31:0] val);
        begin
            @(negedge clk);
            we = 1; rd = r; wdata = val;
            @(negedge clk);   // a rising edge happens in between -> write occurs
            we = 0;
        end
    endtask

    task check(input [4:0] r, input [31:0] expected);
        begin
            rs1 = r; rs2 = r; #1;
            if (rdata1 !== expected || rdata2 !== expected) begin
                $display("FAIL: x%0d -> port1=%h port2=%h, expected %h", r, rdata1, rdata2, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("regfile_tb.vcd");
        $dumpvars(0, regfile_tb);
        we = 0; rs1 = 0; rs2 = 0; rd = 0; wdata = 0;

        // basic writes and reads
        write_reg(5'd1,  32'hDEADBEEF);
        write_reg(5'd2,  32'h12345678);
        write_reg(5'd31, 32'hCAFEF00D);
        check(5'd1,  32'hDEADBEEF);
        check(5'd2,  32'h12345678);
        check(5'd31, 32'hCAFEF00D);

        // x0 must ignore writes
        write_reg(5'd0, 32'hFFFFFFFF);
        check(5'd0, 32'd0);

        // read two different registers at once
        rs1 = 5'd1; rs2 = 5'd2; #1;
        if (rdata1 !== 32'hDEADBEEF || rdata2 !== 32'h12345678) begin
            $display("FAIL: dual read");
            errors = errors + 1;
        end

        // we = 0 must NOT write
        @(negedge clk); we = 0; rd = 5'd1; wdata = 32'h00000000;
        @(negedge clk);
        check(5'd1, 32'hDEADBEEF);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule