// control.v - main control unit for single-cycle RV32I
module control (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire       funct7_5,     // instr[30]
    output reg        reg_write,
    output reg        alu_a_sel,    // 0 = rs1, 1 = PC
    output reg        alu_src,      // 0 = rs2, 1 = imm
    output reg        mem_write,
    output reg  [1:0] result_src,   // 00 ALU, 01 memory, 10 PC+4, 11 imm
    output reg        branch,
    output reg        jump,
    output reg        jalr,
    output reg  [3:0] alu_ctrl
);
    localparam OP_R      = 7'b0110011;
    localparam OP_IMM    = 7'b0010011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;

    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SUB  = 4'b1000;
    localparam ALU_SLT  = 4'b0010;
    localparam ALU_SLTU = 4'b0011;

    always @(*) begin
        // safe defaults: write nothing, store nothing, jump nowhere
        reg_write  = 1'b0;
        alu_a_sel  = 1'b0;
        alu_src    = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'b00;
        branch     = 1'b0;
        jump       = 1'b0;
        jalr       = 1'b0;
        alu_ctrl   = ALU_ADD;

        case (opcode)
            OP_R: begin                     // add, sub, and, or, ...
                reg_write = 1'b1;
                alu_ctrl  = {funct7_5, funct3};
            end
            OP_IMM: begin                   // addi, andi, slli, srai, ...
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_ctrl  = (funct3 == 3'b101) ? {funct7_5, funct3} : {1'b0, funct3};
            end
            OP_LOAD: begin                  // lw: address = rs1 + imm
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                result_src = 2'b01;
            end
            OP_STORE: begin                 // sw: address = rs1 + imm
                alu_src   = 1'b1;
                mem_write = 1'b1;
            end
            OP_BRANCH: begin                // beq, bne, blt, bge, bltu, bgeu
                branch = 1'b1;
                case (funct3[2:1])
                    2'b00:   alu_ctrl = ALU_SUB;    // beq / bne
                    2'b10:   alu_ctrl = ALU_SLT;    // blt / bge
                    2'b11:   alu_ctrl = ALU_SLTU;   // bltu / bgeu
                    default: alu_ctrl = ALU_SUB;
                endcase
            end
            OP_JAL: begin                   // rd = PC+4, jump to PC + imm
                reg_write  = 1'b1;
                jump       = 1'b1;
                result_src = 2'b10;
            end
            OP_JALR: begin                  // rd = PC+4, jump to rs1 + imm
                reg_write  = 1'b1;
                jalr       = 1'b1;
                alu_src    = 1'b1;
                result_src = 2'b10;
            end
            OP_LUI: begin                   // rd = imm
                reg_write  = 1'b1;
                result_src = 2'b11;
            end
            OP_AUIPC: begin                 // rd = PC + imm
                reg_write = 1'b1;
                alu_a_sel = 1'b1;
                alu_src   = 1'b1;
            end
            default: ;                      // unknown opcode: do nothing
        endcase
    end
endmodule