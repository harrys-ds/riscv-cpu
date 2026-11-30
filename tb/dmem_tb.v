`timescale 1ns/1ps
module dmem_tb;
    reg         clk = 0;
    reg         we = 0;
    reg  [2:0]  funct3 = 3'b010;
    reg  [31:0] addr = 0, wdata = 0;
    wire [31:0] rdata;
    integer errors = 0;

    dmem #(.DEPTH(256)) dut (.clk(clk), .we(we), .funct3(funct3),
                             .addr(addr), .wdata(wdata), .rdata(rdata));

    always #5 clk = ~clk;

    task store(input [2:0] f3, input [31:0] a, input [31:0] d);
        begin
            @(negedge clk);
            we = 1; funct3 = f3; addr = a; wdata = d;
            @(negedge clk);
            we = 0;
        end
    endtask

    task load(input [2:0] f3, input [31:0] a, input [31:0] expected);
        begin
            funct3 = f3; addr = a; #1;
            if (rdata !== expected) begin
                $display("FAIL: load f3=%b addr=%h -> got %h, expected %h", f3, a, rdata, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dmem_tb.vcd");
        $dumpvars(0, dmem_tb);

        // word store + load
        store(3'b010, 32'd0, 32'hDEADBEEF);       // sw
        load (3'b010, 32'd0, 32'hDEADBEEF);       // lw

        // byte loads (little-endian: addr0=EF, addr1=BE, addr2=AD, addr3=DE)
        load (3'b000, 32'd0, 32'hFFFFFFEF);       // lb  -> sign-extended
        load (3'b100, 32'd0, 32'h000000EF);       // lbu -> zero-extended
        load (3'b100, 32'd1, 32'h000000BE);       // lbu addr 1
        load (3'b000, 32'd3, 32'hFFFFFFDE);       // lb  addr 3

        // halfword loads
        load (3'b001, 32'd0, 32'hFFFFBEEF);       // lh
        load (3'b101, 32'd2, 32'h0000DEAD);       // lhu upper half

        // partial stores must not clobber neighbours
        store(3'b000, 32'd1, 32'h00000012);       // sb 0x12 -> addr 1
        load (3'b010, 32'd0, 32'hDEAD12EF);
        store(3'b001, 32'd2, 32'h00005678);       // sh 0x5678 -> addr 2
        load (3'b010, 32'd0, 32'h567812EF);

        // different word, original word untouched
        store(3'b010, 32'd4, 32'h11223344);
        load (3'b010, 32'd4, 32'h11223344);
        load (3'b010, 32'd0, 32'h567812EF);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule