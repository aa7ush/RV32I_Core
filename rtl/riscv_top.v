`timescale 1ns / 1ps

module riscv_top (
    input  wire        clk,
    input  wire        rst,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_instr,
    output wire [31:0] debug_alu_res
);

    // Program Counter & Instruction Fetch
    wire [31:0] pc_curr, pc_next, pc_plus4, pc_target;
    wire [31:0] instr;

    assign pc_plus4  = pc_curr + 32'd4;
    assign debug_pc  = pc_curr;
    assign debug_instr = instr;

    // Instruction Fields
    wire [6:0] opcode   = instr[6:0];
    wire [4:0] rd       = instr[11:7];
    wire [2:0] funct3   = instr[14:12];
    wire [4:0] rs1      = instr[19:15];
    wire [4:0] rs2      = instr[24:20];
    wire       funct7_5 = instr[30];

    // Control Signals
    wire       reg_write, alu_src_a, alu_src_b, mem_read, mem_write;
    wire       branch, jump, jalr;
    wire [1:0] wb_sel, alu_op;
    wire [3:0] alu_ctrl;

    // Datapath Wires
    wire [31:0] rd1, rd2, imm_out, wb_data;
    wire [31:0] alu_in_a, alu_in_b, alu_result;
    wire [31:0] dmem_read_data;
    wire        alu_zero, alu_lt, alu_ltu;

    assign debug_alu_res = alu_result;

    // Branch Resolution Unit using ALU flags
    reg take_branch;
    always @(*) begin
        if (!branch) begin
            take_branch = 1'b0;
        end else begin
            case (funct3)
                3'b000:  take_branch = alu_zero;   // BEQ
                3'b001:  take_branch = ~alu_zero;  // BNE
                3'b100:  take_branch = alu_lt;     // BLT
                3'b101:  take_branch = ~alu_lt;    // BGE
                3'b110:  take_branch = alu_ltu;    // BLTU
                3'b111:  take_branch = ~alu_ltu;   // BGEU
                default: take_branch = 1'b0;
            endcase
        end
    end

    // Next PC Selection (JALR vs Branch/JAL vs PC+4)
    assign pc_target = pc_curr + imm_out;
    assign pc_next   = jalr                  ? (alu_result & ~32'd1) :
                       (jump || take_branch) ? pc_target :
                                               pc_plus4;

    // ALU Operand Muxes
    assign alu_in_a = alu_src_a ? pc_curr : rd1;
    assign alu_in_b = alu_src_b ? imm_out : rd2;

    // Write-Back Mux
    assign wb_data  = (wb_sel == 2'b00) ? alu_result     :
                      (wb_sel == 2'b01) ? dmem_read_data :
                      (wb_sel == 2'b10) ? pc_plus4       :
                                          imm_out;       // 2'b11: LUI

    // Module Instantiations
    pc u_pc (
        .clk(clk), .rst(rst), .pc_next(pc_next), .pc_out(pc_curr)
    );

    imem u_imem (
        .addr(pc_curr), .instr(instr)
    );

    control u_control (
        .opcode(opcode), .reg_write(reg_write), .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b), .mem_read(mem_read), .mem_write(mem_write),
        .wb_sel(wb_sel), .branch(branch), .jump(jump), .jalr(jalr), .alu_op(alu_op)
    );

    regfile u_regfile (
        .clk(clk), .we(reg_write), .rs1(rs1), .rs2(rs2),
        .rd(rd), .wd(wb_data), .rd1(rd1), .rd2(rd2)
    );

    imm_gen u_imm_gen (
        .instr(instr), .imm_out(imm_out)
    );

    alu_control u_alu_control (
        .alu_op(alu_op), .funct3(funct3), .funct7_5(funct7_5), .alu_ctrl(alu_ctrl)
    );

    alu u_alu (
        .a(alu_in_a), .b(alu_in_b), .alu_ctrl(alu_ctrl),
        .result(alu_result), .zero(alu_zero), .lt(alu_lt), .ltu(alu_ltu)
    );

    dmem u_dmem (
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write),
        .funct3(funct3), .addr(alu_result), .write_data(rd2),
        .read_data(dmem_read_data)
    );

endmodule