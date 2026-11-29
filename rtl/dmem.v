`timescale 1ns / 1ps

module dmem (
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    output reg  [31:0] read_data
);

    // 256 words = 1 KB Data RAM
    reg [31:0] ram [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            ram[i] = 32'b0;
    end

    wire [31:0] word_read = ram[addr[9:2]];
    wire [1:0]  byte_off  = addr[1:0];

    // Synchronous Write (SB, SH, SW)
    always @(posedge clk) begin
        if (mem_write) begin
            case (funct3)
                3'b000: begin // SB
                    case (byte_off)
                        2'b00: ram[addr[9:2]][7:0]   <= write_data[7:0];
                        2'b01: ram[addr[9:2]][15:8]  <= write_data[7:0];
                        2'b10: ram[addr[9:2]][23:16] <= write_data[7:0];
                        2'b11: ram[addr[9:2]][31:24] <= write_data[7:0];
                    endcase
                end
                3'b001: begin // SH
                    if (byte_off[1] == 1'b0)
                        ram[addr[9:2]][15:0]  <= write_data[15:0];
                    else
                        ram[addr[9:2]][31:16] <= write_data[15:0];
                end
                3'b010: ram[addr[9:2]] <= write_data; // SW
                default: ;
            endcase
        end
    end

    // Asynchronous Read with Sign/Zero Extension (LB, LH, LW, LBU, LHU)
    reg [7:0]  selected_byte;
    reg [15:0] selected_half;

    always @(*) begin
        case (byte_off)
            2'b00: selected_byte = word_read[7:0];
            2'b01: selected_byte = word_read[15:8];
            2'b10: selected_byte = word_read[23:16];
            2'b11: selected_byte = word_read[31:24];
        endcase

        selected_half = byte_off[1] ? word_read[31:16] : word_read[15:0];

        if (!mem_read) begin
            read_data = 32'b0;
        end else begin
            case (funct3)
                3'b000:  read_data = {{24{selected_byte[7]}}, selected_byte}; // LB
                3'b001:  read_data = {{16{selected_half[15]}}, selected_half}; // LH
                3'b010:  read_data = word_read;                               // LW
                3'b100:  read_data = {24'b0, selected_byte};                  // LBU
                3'b101:  read_data = {16'b0, selected_half};                  // LHU
                default: read_data = word_read;
            endcase
        end
    end

endmodule