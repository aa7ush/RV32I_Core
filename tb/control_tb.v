`timescale 1ns / 1ps

module control_tb;

    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg        funct7_5;

    wire       reg_write, alu_src_a, alu_src_b, mem_read, mem_write, branch, jump, jalr;
    wire [1:0] wb_sel, alu_op;
    wire [3:0] alu_ctrl;

    integer errors = 0;

    control u_ctrl (
        .opcode(opcode), .reg_write(reg_write), .alu_src_a(alu_src_a), .alu_src_b(alu_src_b),
        .mem_read(mem_read), .mem_write(mem_write), .wb_sel(wb_sel), .branch(branch),
        .jump(jump), .jalr(jalr), .alu_op(alu_op)
    );

    alu_control u_alu_ctrl (
        .alu_op(alu_op), .funct3(funct3), .funct7_5(funct7_5), .alu_ctrl(alu_ctrl)
    );

    initial begin
        // 1. SUB (R-type: opcode=0110011, funct3=000, funct7_5=1) -> alu_ctrl = 0001
        opcode = 7'b0110011; funct3 = 3'b000; funct7_5 = 1'b1; #5;
        if (alu_ctrl !== 4'b0001 || !reg_write || alu_src_b) begin
            $display("FAIL: SUB decode mismatch (alu_ctrl=%b)", alu_ctrl); errors = errors + 1;
        end

        // 2. ADDI with negative immediate where instr[30]=1 -> MUST stay ADD (0000), not SUB!
        opcode = 7'b0010011; funct3 = 3'b000; funct7_5 = 1'b1; #5;
        if (alu_ctrl !== 4'b0000 || !reg_write || !alu_src_b) begin
            $display("FAIL: Negative ADDI erroneously decoded as SUB (alu_ctrl=%b)", alu_ctrl); errors = errors + 1;
        end

        // 3. SRAI (I-type: opcode=0010011, funct3=101, funct7_5=1) -> alu_ctrl = 0111
        opcode = 7'b0010011; funct3 = 3'b101; funct7_5 = 1'b1; #5;
        if (alu_ctrl !== 4'b0111) begin
            $display("FAIL: SRAI decode mismatch (alu_ctrl=%b)", alu_ctrl); errors = errors + 1;
        end

        // 4. LW (opcode=0000011) -> mem_read=1, reg_write=1, wb_sel=01, alu_ctrl=0000
        opcode = 7'b0000011; funct3 = 3'b010; funct7_5 = 1'b0; #5;
        if (!mem_read || !reg_write || wb_sel !== 2'b01 || alu_ctrl !== 4'b0000) begin
            $display("FAIL: LW decode mismatch"); errors = errors + 1;
        end

        // 5. SW (opcode=0100011) -> mem_write=1, reg_write=0
        opcode = 7'b0100011; funct3 = 3'b010; funct7_5 = 1'b0; #5;
        if (!mem_write || reg_write) begin
            $display("FAIL: SW decode mismatch"); errors = errors + 1;
        end

        if (errors == 0)
            $display("SUCCESS: All Control and ALU_Control tests passed.");
        else
            $display("FAILURE: %0d errors detected.", errors);

        $finish;
    end

endmodule