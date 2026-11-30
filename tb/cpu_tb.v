`timescale 1ns/1ps
module cpu_tb;
    reg clk = 0;
    reg rst = 1;
    integer errors = 0;

    cpu #(.IMEM_FILE("programs/sum.hex")) dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    // print each instruction as it executes
    always @(posedge clk)
        if (!rst) $display("pc=%h  instr=%h", dut.pc_cur, dut.instr);

    task check_reg(input [4:0] r, input [31:0] expected);
        begin
            if (dut.u_rf.regs[r] !== expected) begin
                $display("FAIL: x%0d = %h, expected %h", r, dut.u_rf.regs[r], expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("cpu_tb.vcd");
        $dumpvars(0, cpu_tb);

        repeat (2) @(negedge clk);
        rst = 0;

        repeat (60) @(posedge clk);   // program needs ~41 cycles
        #1;

        check_reg(1, 32'd55);          // sum
        check_reg(2, 32'd11);          // i
        check_reg(3, 32'd11);          // limit
        check_reg(4, 32'd55);          // loaded back from memory
        check_reg(5, 32'h12345000);    // lui
        check_reg(6, 32'h00000028);    // jal return address
        check_reg(7, 32'd0);           // skipped instruction
        check_reg(8, 32'hFFFFFFFB);    // -5
        check_reg(9, 32'd1);           // slt

        if (dut.u_dmem.mem[0] !== 32'd55) begin
            $display("FAIL: mem[0] = %h, expected 55", dut.u_dmem.mem[0]);
            errors = errors + 1;
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule