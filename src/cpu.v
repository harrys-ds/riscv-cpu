// cpu.v - single-cycle RV32I CPU (top level)
module cpu #(
    parameter IMEM_FILE = "programs/prog.hex"
) (
    input wire clk,
    input wire rst
);
    // ================= FETCH =================
    wire [31:0] pc_cur, pc_next, pc_plus4, instr;

    pc u_pc (.clk(clk), .rst(rst), .pc_next(pc_next), .pc(pc_cur));

    imem #(.DEPTH(256), .INIT_FILE(IMEM_FILE))
        u_imem (.addr(pc_cur), .instr(instr));

    assign pc_plus4 = pc_cur + 32'd4;

    // ================= DECODE =================
    wire [6:0] opcode   = instr[6:0];
    wire [4:0] rd       = instr[11:7];
    wire [2:0] funct3   = instr[14:12];
    wire [4:0] rs1      = instr[19:15];
    wire [4:0] rs2      = instr[24:20];
    wire       funct7_5 = instr[30];

    wire       reg_write, alu_a_sel, alu_src, mem_write, branch, jump, jalr;
    wire [1:0] result_src;
    wire [3:0] alu_ctrl;

    control u_ctrl (.opcode(opcode), .funct3(funct3), .funct7_5(funct7_5),
                    .reg_write(reg_write), .alu_a_sel(alu_a_sel), .alu_src(alu_src),
                    .mem_write(mem_write), .result_src(result_src), .branch(branch),
                    .jump(jump), .jalr(jalr), .alu_ctrl(alu_ctrl));

    wire [31:0] imm;
    immgen u_imm (.instr(instr), .imm(imm));

    wire [31:0] rdata1, rdata2, result;

    regfile u_rf (.clk(clk), .we(reg_write & ~rst),
                  .rs1(rs1), .rs2(rs2), .rd(rd), .wdata(result),
                  .rdata1(rdata1), .rdata2(rdata2));

    // ================= EXECUTE =================
    wire [31:0] alu_a = alu_a_sel ? pc_cur : rdata1;
    wire [31:0] alu_b = alu_src   ? imm    : rdata2;
    wire [31:0] alu_result;
    wire        zero;

    alu u_alu (.a(alu_a), .b(alu_b), .alu_ctrl(alu_ctrl),
               .result(alu_result), .zero(zero));

    // Branch decision
    reg branch_cond;
    always @(*) begin
        case (funct3)
            3'b000:  branch_cond =  zero;   // beq : a - b == 0
            3'b001:  branch_cond = ~zero;   // bne : a - b != 0
            3'b100:  branch_cond = ~zero;   // blt : SLT gave 1
            3'b101:  branch_cond =  zero;   // bge : SLT gave 0
            3'b110:  branch_cond = ~zero;   // bltu: SLTU gave 1
            3'b111:  branch_cond =  zero;   // bgeu: SLTU gave 0
            default: branch_cond = 1'b0;
        endcase
    end
    wire take_branch = branch & branch_cond;

    // Next PC
    wire [31:0] pc_target   = pc_cur + imm;                // branches + jal
    wire [31:0] jalr_target = {alu_result[31:1], 1'b0};    // rs1 + imm, bit 0 cleared

    assign pc_next = jalr                 ? jalr_target :
                     (jump | take_branch) ? pc_target   :
                                            pc_plus4;

    // ================= MEMORY =================
    wire [31:0] mem_rdata;

    dmem #(.DEPTH(256)) u_dmem (.clk(clk), .we(mem_write & ~rst), .funct3(funct3),
                                .addr(alu_result), .wdata(rdata2), .rdata(mem_rdata));

    // ================= WRITE BACK =================
    assign result = (result_src == 2'b00) ? alu_result :
                    (result_src == 2'b01) ? mem_rdata  :
                    (result_src == 2'b10) ? pc_plus4   :
                                            imm;
endmodule