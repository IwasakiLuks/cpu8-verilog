`timescale 1ns/1ps
`default_nettype none

module cpu8_tb;
    reg clk = 1'b0;
    reg reset = 1'b1;
    reg [15:0] instruction = 16'h0000;
    always #5 clk = ~clk;

    wire [7:0] pc, out_data;
    wire zero, out_valid, halted, fault;
    integer checked_cycles = 0;

    cpu8 dut (
        .clk(clk), .reset(reset), .pc(pc), .instruction(instruction),
        .zero(zero), .out_data(out_data), .out_valid(out_valid),
        .halted(halted), .fault(fault)
    );

    task reset_cpu;
        begin
            reset = 1'b1;
            @(negedge clk);
            if ({pc, zero, out_data, out_valid, halted, fault} !== 20'b0)
                $fatal(1, "Estado incorreto apos reset.");
            reset = 1'b0;
        end
    endtask

    task step;
        input [15:0] word;
        input [7:0] expected_pc;
        input expected_zero;
        reg expected_out_valid;
        begin
            expected_out_valid = !halted && word[15:12] == 4'hB;
            instruction = word;
            @(negedge clk);
            checked_cycles = checked_cycles + 1;
            if (pc !== expected_pc || zero !== expected_zero || out_valid !== expected_out_valid)
                $fatal(1, "Instrucao %04h: PC=%02h (esperado %02h), Z=%b (esperado %b), out_valid=%b (esperado %b).",
                       word, pc, expected_pc, zero, expected_zero, out_valid, expected_out_valid);
        end
    endtask

    task expect_output;
        input [7:0] expected;
        begin
            if (out_data !== expected)
                $fatal(1, "OUT retornou %02h, esperado %02h.", out_data, expected);
        end
    endtask

    task expect_halt;
        input expected_fault;
        begin
            if (halted !== 1'b1 || fault !== expected_fault)
                $fatal(1, "Parada incorreta: halted=%b, fault=%b.", halted, fault);
        end
    endtask

    initial begin
        reset_cpu;
        step(16'h0000, 8'h01, 1'b0);
        step(16'h10FF, 8'h02, 1'b0);
        step(16'h1401, 8'h03, 1'b0);
        step(16'h2100, 8'h04, 1'b1);
        step(16'hB000, 8'h05, 1'b1);
        expect_output(8'h00);
        step(16'hA020, 8'h20, 1'b1);
        step(16'h180F, 8'h21, 1'b0);
        step(16'h3100, 8'h22, 1'b0);
        step(16'hB000, 8'h23, 1'b0);
        expect_output(8'hFF);
        step(16'h4200, 8'h24, 1'b0);
        step(16'hB000, 8'h25, 1'b0);
        expect_output(8'h0F);
        step(16'h6200, 8'h26, 1'b1);
        step(16'h5200, 8'h27, 1'b0);
        step(16'hCC00, 8'h28, 1'b0);
        step(16'h8CFF, 8'h29, 1'b0);
        step(16'h1C00, 8'h2A, 1'b1);
        step(16'h74FF, 8'h2B, 1'b0);
        step(16'hB400, 8'h2C, 1'b0);
        expect_output(8'h0F);
        step(16'hBC00, 8'h2D, 1'b0);
        expect_output(8'h00);
        step(16'hA042, 8'h2E, 1'b0);
        step(16'h90FF, 8'hFF, 1'b0);
        step(16'h0000, 8'h00, 1'b0);
        step(16'hF000, 8'h00, 1'b0);
        expect_halt(1'b0);
        step(16'hB400, 8'h00, 1'b0);
        expect_output(8'h00);
        expect_halt(1'b0);

        reset_cpu;
        step(16'hB400, 8'h01, 1'b0);
        expect_output(8'h00);
        step(16'hD000, 8'h01, 1'b0);
        expect_halt(1'b1);
        reset_cpu;
        step(16'hE000, 8'h00, 1'b0);
        expect_halt(1'b1);

        $display("Testes da CPU passaram (%0d ciclos verificados).", checked_cycles);
        $finish;
    end
endmodule

`default_nettype wire
