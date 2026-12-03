`timescale 1ns/1ps
`default_nettype none

module demo_tb;
    reg clk = 1'b0;
    reg reset = 1'b1;
    always #5 clk = ~clk;

    wire [7:0] pc;
    wire [7:0] out_data;
    wire out_valid, halted, fault;
    reg [15:0] rom [0:255];

    cpu8 dut (
        .clk(clk), .reset(reset), .pc(pc), .instruction(rom[pc]),
        .zero(), .out_data(out_data), .out_valid(out_valid),
        .halted(halted), .fault(fault)
    );

    integer address;
    integer cycles = 0;
    integer outputs_seen = 0;
    reg [7:0] executed_pc;
    reg [4095:0] vcd_path;

    initial begin
        for (address = 0; address < 256; address = address + 1)
            rom[address] = 16'hF000;
        $readmemh("programas/soma.hex", rom, 0, 10);

        if ($value$plusargs("vcd=%s", vcd_path)) begin
            $dumpfile(vcd_path);
            $dumpvars(0, demo_tb);
        end

        @(negedge clk);
        reset = 1'b0;

        while (!halted && cycles < 100) begin
            executed_pc = pc;
            @(negedge clk);
            cycles = cycles + 1;
            if (out_valid) begin
                outputs_seen = outputs_seen + 1;
                $display("OUT em PC=0x%02h: %0d (0x%02h)",
                         executed_pc, out_data, out_data);
                if (out_data !== 8'd15)
                    $fatal(1, "A soma deveria ser 15.");
            end
        end

        if (halted !== 1'b1 || fault !== 1'b0 || pc !== 8'h0A || outputs_seen != 1)
            $fatal(1, "O programa deveria emitir uma saída e parar em HLT.");
        $display("HLT em PC=0x%02h apos %0d ciclos.", pc, cycles);
        $finish;
    end
endmodule

`default_nettype wire
