// dmem.v - data memory with byte/halfword/word loads and stores
module dmem #(
    parameter DEPTH = 256                  // number of 32-bit words
) (
    input  wire        clk,
    input  wire        we,                 // write enable (stores)
    input  wire [2:0]  funct3,             // size + signedness
    input  wire [31:0] addr,               // byte address (from ALU)
    input  wire [31:0] wdata,              // data to store (from rs2)
    output reg  [31:0] rdata               // loaded data
);
    localparam AW = $clog2(DEPTH);

    reg [31:0] mem [0:DEPTH-1];

    integer i;
    initial for (i = 0; i < DEPTH; i = i + 1) mem[i] = 32'd0;

    wire [AW-1:0] word_addr = addr[AW+1:2];   // which word
    wire [1:0]    byte_off  = addr[1:0];      // which byte inside it
    wire [31:0]   word      = mem[word_addr];

    // ---------- Stores: clocked, only touch the selected bytes ----------
    always @(posedge clk) begin
        if (we) begin
            case (funct3[1:0])
                2'b00: begin                                    // sb
                    case (byte_off)
                        2'b00: mem[word_addr][7:0]   <= wdata[7:0];
                        2'b01: mem[word_addr][15:8]  <= wdata[7:0];
                        2'b10: mem[word_addr][23:16] <= wdata[7:0];
                        2'b11: mem[word_addr][31:24] <= wdata[7:0];
                    endcase
                end
                2'b01: begin                                    // sh
                    if (byte_off[1]) mem[word_addr][31:16] <= wdata[15:0];
                    else             mem[word_addr][15:0]  <= wdata[15:0];
                end
                default: mem[word_addr] <= wdata;               // sw
            endcase
        end
    end

    // ---------- Loads: combinational, pick bytes then extend ----------
    reg [7:0]  byte_sel;
    reg [15:0] half_sel;

    always @(*) begin
        case (byte_off)
            2'b00:   byte_sel = word[7:0];
            2'b01:   byte_sel = word[15:8];
            2'b10:   byte_sel = word[23:16];
            default: byte_sel = word[31:24];
        endcase

        half_sel = byte_off[1] ? word[31:16] : word[15:0];

        case (funct3)
            3'b000:  rdata = {{24{byte_sel[7]}},  byte_sel};   // lb
            3'b001:  rdata = {{16{half_sel[15]}}, half_sel};   // lh
            3'b100:  rdata = {24'b0, byte_sel};                // lbu
            3'b101:  rdata = {16'b0, half_sel};                // lhu
            default: rdata = word;                             // lw
        endcase
    end
endmodule