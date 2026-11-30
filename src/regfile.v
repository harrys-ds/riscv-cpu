// regfile.v - RV32I register file: 32 x 32-bit, 2 read ports, 1 write port
module regfile (
    input  wire        clk,
    input  wire        we,      // write enable
    input  wire [4:0]  rs1,     // read address 1
    input  wire [4:0]  rs2,     // read address 2
    input  wire [4:0]  rd,      // write address
    input  wire [31:0] wdata,   // data to write
    output wire [31:0] rdata1,
    output wire [31:0] rdata2
);
    reg [31:0] regs [31:0];   // 32 registers, each 32 bits
        integer i;
    initial for (i = 0; i < 32; i = i + 1) regs[i] = 32'd0;
    

    // Write: happens on the clock edge
    always @(posedge clk) begin
        if (we && rd != 5'd0)
            regs[rd] <= wdata;
    end

    // Read: combinational, x0 always reads 0
    assign rdata1 = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
    assign rdata2 = (rs2 == 5'd0) ? 32'd0 : regs[rs2];
endmodule