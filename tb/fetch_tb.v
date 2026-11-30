`timescale 1ns/1ps
module fetch_tb;
    reg         clk = 0;
    reg         rst = 1;
    wire [31:0] pc_val, instr;
    reg  [31:0] expected [0:4];
    integer     errors = 0;
    integer     i;

    pc u_pc (.clk(clk), .rst(rst), .pc_next(pc_val + 32'd4), .pc(pc_val));

    imem #(.DEPTH(256), .INIT_FILE("programs/test_fetch.hex"))
        u_imem (.addr(pc_val), .instr(instr));

    always #5 clk = ~clk;

    initial begin
        $dumpfile("fetch_tb.vcd");
        $dumpvars(0, fetch_tb);

        expected[0] = 32'h00500093;
        expected[1] = 32'hFFF00093;
        expected[2] = 32'h0080A103;
        expected[3] = 32'h0020A623;
        expected[4] = 32'h00208463;

        @(negedge clk);          // a rising edge has happened with rst=1 -> PC = 0
        rst = 0;

        for (i = 0; i < 5; i = i + 1) begin
            if (pc_val !== i * 4 || instr !== expected[i]) begin
                $display("FAIL: step %0d -> pc=%h instr=%h, expected pc=%h instr=%h",
                         i, pc_val, instr, i * 4, expected[i]);
                errors = errors + 1;
            end
            @(negedge clk);      // next rising edge moves PC forward by 4
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule