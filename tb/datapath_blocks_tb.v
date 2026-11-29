`timescale 1ns / 1ps

module datapath_blocks_tb;

    reg         clk = 0;
    reg         rst;
    reg  [31:0] pc_next;
    wire [31:0] pc_out;

    reg         we;
    reg  [4:0]  rs1, rs2, rd;
    reg  [31:0] wd;
    wire [31:0] rd1, rd2;

    reg  [31:0] instr;
    wire [31:0] imm_out;

    integer errors = 0;

    always #5 clk = ~clk;

    pc u_pc (
        .clk(clk), .rst(rst), .pc_next(pc_next), .pc_out(pc_out)
    );

    regfile u_rf (
        .clk(clk), .we(we), .rs1(rs1), .rs2(rs2), .rd(rd), .wd(wd), .rd1(rd1), .rd2(rd2)
    );

    imm_gen u_imm (
        .instr(instr), .imm_out(imm_out)
    );

    initial begin
        // 1. Test PC reset and increment
        rst = 1; pc_next = 32'h0000_0004; we = 0;
        @(posedge clk); #1;
        if (pc_out !== 32'h0000_0000) begin $display("FAIL: PC did not reset"); errors = errors + 1; end

        rst = 0;
        @(posedge clk); #1;
        if (pc_out !== 32'h0000_0004) begin $display("FAIL: PC did not update to 4"); errors = errors + 1; end

        // 2. Test Register File: x0 hardwired to 0 & normal write/read
        we = 1; rd = 5'd0; wd = 32'hDEAD_BEEF; rs1 = 5'd0; rs2 = 5'd5;
        @(posedge clk); #1;
        if (rd1 !== 32'h0000_0000) begin $display("FAIL: x0 was overwritten!"); errors = errors + 1; end

        rd = 5'd5; wd = 32'h1234_5678;
        @(posedge clk); #1;
        if (rd2 !== 32'h1234_5678) begin $display("FAIL: x5 write/read mismatch"); errors = errors + 1; end

        // 3. Test Immediate Generator: I-type negative (-4 = 0xFFFFFFFC) -> ADDI x1, x0, -4 (0xFFC00093)
        instr = 32'hFFC0_0093; #1;
        if (imm_out !== 32'hFFFF_FFFC) begin $display("FAIL: I-type sign extension got %h", imm_out); errors = errors + 1; end

        // B-type negative branch offset (-8 = 0xFFFFFFF8) -> BEQ x0, x0, -8 (0xFE000CE3)
        instr = 32'hFE00_0CE3; #1;
        if (imm_out !== 32'hFFFF_FFF8) begin $display("FAIL: B-type sign extension got %h", imm_out); errors = errors + 1; end

        // U-type upper immediate -> LUI x1, 0x12345 (0x123450B7)
        instr = 32'h1234_50B7; #1;
        if (imm_out !== 32'h1234_5000) begin $display("FAIL: U-type immediate got %h", imm_out); errors = errors + 1; end

        if (errors == 0)
            $display("SUCCESS: All PC, RegFile, and ImmGen tests passed.");
        else
            $display("FAILURE: %0d errors detected.", errors);

        $finish;
    end

endmodule