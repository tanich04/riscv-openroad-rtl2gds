`timescale 1ns/1ps

module tb_picorv32;
    reg clk = 1'b0;
    reg resetn = 1'b0;

    wire        imem_valid;
    wire [31:0] imem_addr;
    reg  [31:0] imem_rdata;
    wire        dmem_valid;
    wire        dmem_we;
    wire [31:0] dmem_addr;
    wire [31:0] dmem_wdata;
    reg  [31:0] dmem_rdata;
    wire        trap;

    reg [31:0] imem [0:63];
    reg [31:0] dmem [0:63];

    picorv32 dut (
        .clk(clk),
        .resetn(resetn),
        .imem_valid(imem_valid),
        .imem_addr(imem_addr),
        .imem_rdata(imem_rdata),
        .dmem_valid(dmem_valid),
        .dmem_we(dmem_we),
        .dmem_addr(dmem_addr),
        .dmem_wdata(dmem_wdata),
        .dmem_rdata(dmem_rdata),
        .dmem_ready(1'b1),
        .trap(trap)
    );

    always #10 clk = ~clk;

    function [31:0] r_type;
        input [6:0] funct7;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            r_type = {funct7, rs2, rs1, funct3, rd, opcode};
        end
    endfunction

    function [31:0] i_type;
        input [11:0] imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            i_type = {imm, rs1, funct3, rd, opcode};
        end
    endfunction

    function [31:0] s_type;
        input [11:0] imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [6:0] opcode;
        begin
            s_type = {imm[11:5], rs2, rs1, funct3, imm[4:0], opcode};
        end
    endfunction

    integer cycle;

    initial begin
        imem[0] = i_type(12'd5,  5'd0, 3'b000, 5'd1, 7'b0010011); // addi x1,x0,5
        imem[1] = i_type(12'd7,  5'd0, 3'b000, 5'd2, 7'b0010011); // addi x2,x0,7
        imem[2] = r_type(7'd0,   5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011); // add x3,x1,x2
        imem[3] = s_type(12'd0,  5'd3, 5'd0, 3'b010, 7'b0100011); // sw x3,0(x0)
        imem[4] = i_type(12'd0,  5'd0, 3'b010, 5'd4, 7'b0000011); // lw x4,0(x0)
        imem[5] = i_type(12'd1,  5'd4, 3'b000, 5'd5, 7'b0010011); // addi x5,x4,1
        imem[6] = i_type(12'd0,  5'd0, 3'b000, 5'd0, 7'b1100111); // jalr x0,0(x0)

        for (cycle = 0; cycle < 64; cycle = cycle + 1)
            dmem[cycle] = 32'd0;

        repeat (3) @(posedge clk);
        resetn = 1'b1;

        for (cycle = 0; cycle < 40; cycle = cycle + 1)
            @(posedge clk);

        if (trap) begin
            $display("FAIL: unexpected trap");
            $finish;
        end
        if (dmem[0] !== 32'd12) begin
            $display("FAIL: expected dmem[0]=12, got %0d", dmem[0]);
            $finish;
        end

        $display("PASS: compact picorv32 executed ALU/store/load sequence");
        $finish;
    end

    always @* begin
        imem_rdata = imem[imem_addr[7:2]];
        dmem_rdata = dmem[dmem_addr[7:2]];
    end

    always @(posedge clk) begin
        if (dmem_valid && dmem_we)
            dmem[dmem_addr[7:2]] <= dmem_wdata;
    end
endmodule
