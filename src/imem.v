// imem.v - instruction memory (ROM), loaded from a hex file
module imem #(
    parameter DEPTH     = 256,           // number of 32-bit words
    parameter INIT_FILE = "prog.hex"
) (
    input  wire [31:0] addr,             // byte address (from PC)
    output wire [31:0] instr
);
    localparam AW = $clog2(DEPTH);       // index bits needed (8 for 256)

    reg [31:0] mem [0:DEPTH-1];

    initial $readmemh(INIT_FILE, mem);

    assign instr = mem[addr[AW+1:2]];
endmodule