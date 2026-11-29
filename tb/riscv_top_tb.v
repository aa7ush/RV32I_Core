`timescale 1ns / 1ps

module riscv_top_tb;

    reg         clk = 0;
    reg         rst = 1;
    wire [31:0] debug_pc;
    wire [31:0] debug_instr;
    wire [31:0] debug_alu_res;

    always #5 clk = ~clk;

    riscv_top uut (
        .clk(clk),
        .rst(rst),
        .debug_pc(debug_pc),
        .debug_instr(debug_instr),
        .debug_alu_res(debug_alu_res)
    );

    initial begin
        $dumpfile("riscv_wave.vcd");
        $dumpvars(0, riscv_top_tb);

        #12 rst = 0;

        // Run for 45 clock cycles (plenty of time for Fibonacci loop + SW + LW)
        #450;

        // Verify final Fibonacci number F(8) = 21 (32'h0000_0015) in x2, memory[0], and x6
        if (uut.u_regfile.regs[2] === 32'd21 &&
            uut.u_dmem.ram[0]     === 32'd21 &&
            uut.u_regfile.regs[6] === 32'd21) begin
            $display("SUCCESS: RV32I Core executed Fibonacci program! x2=%0d, DMEM[0]=%0d, x6=%0d",
                     uut.u_regfile.regs[2], uut.u_dmem.ram[0], uut.u_regfile.regs[6]);
        end else begin
            $display("FAILURE: Expected 21, got x2=%0d, DMEM[0]=%0d, x6=%0d",
                     uut.u_regfile.regs[2], uut.u_dmem.ram[0], uut.u_regfile.regs[6]);
        end

        $finish;
    end

endmodule