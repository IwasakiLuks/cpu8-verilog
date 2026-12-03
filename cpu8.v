`timescale 1ns/1ps
`default_nettype none

module cpu8 (
    input wire clk,
    input wire reset,
    output reg [7:0] pc,
    input wire [15:0] instruction,
    output reg zero,
    output reg [7:0] out_data,
    output reg out_valid,
    output reg halted,
    output reg fault
);
    localparam [3:0]
        NOP = 4'h0, LDI = 4'h1, ADD = 4'h2, SUB = 4'h3,
        AND_OP = 4'h4, OR_OP = 4'h5, XOR_OP = 4'h6, LD = 4'h7,
        ST = 4'h8, JMP = 4'h9, JZ = 4'hA, OUT = 4'hB,
        MOV = 4'hC, HLT = 4'hF;

    reg [7:0] registers [0:3];
    reg [7:0] data_ram [0:255];
    wire [3:0] opcode = instruction[15:12];
    wire [1:0] rd = instruction[11:10];
    wire [1:0] rs = instruction[9:8];
    wire [7:0] operand = instruction[7:0];
    wire [7:0] left = registers[rd];
    wire [7:0] right = registers[rs];
    wire [7:0] memory_data = data_ram[operand];

    reg [7:0] result;
    always @* begin
        case (opcode)
            LDI:    result = operand;
            ADD:    result = left + right;
            SUB:    result = left - right;
            AND_OP: result = left & right;
            OR_OP:  result = left | right;
            XOR_OP: result = left ^ right;
            LD:     result = memory_data;
            MOV:    result = right;
            default: result = 8'h00;
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            pc <= 8'h00;
            registers[0] <= 8'h00;
            registers[1] <= 8'h00;
            registers[2] <= 8'h00;
            registers[3] <= 8'h00;
            zero <= 1'b0;
            out_data <= 8'h00;
            out_valid <= 1'b0;
            halted <= 1'b0;
            fault <= 1'b0;
        end else begin
            out_valid <= 1'b0;
            if (!halted) begin
                pc <= pc + 8'd1;
                case (opcode)
                    NOP: begin end
                    LDI, ADD, SUB, AND_OP, OR_OP, XOR_OP, LD, MOV: begin
                        registers[rd] <= result;
                        zero <= (result == 8'h00);
                    end
                    ST: data_ram[operand] <= left;
                    JMP: pc <= operand;
                    JZ: if (zero) pc <= operand;
                    OUT: begin
                        out_data <= left;
                        out_valid <= 1'b1;
                    end
                    HLT: begin
                        halted <= 1'b1;
                        pc <= pc;
                    end
                    default: begin
                        halted <= 1'b1;
                        fault <= 1'b1;
                        pc <= pc;
                    end
                endcase
            end
        end
    end
endmodule

`default_nettype wire
