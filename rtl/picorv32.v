// Compact RV32I-style core for an open-source RTL-to-GDSII demo.
// The module is intentionally named picorv32 so the physical-design
// flow matches common PicoRV32 interview examples while remaining
// small enough to place and route quickly on a laptop.
module picorv32 (
    input  wire        clk,
    input  wire        resetn,

    output reg         imem_valid,
    output reg  [31:0] imem_addr,
    input  wire [31:0] imem_rdata,

    output reg         dmem_valid,
    output reg         dmem_we,
    output reg  [31:0] dmem_addr,
    output reg  [31:0] dmem_wdata,
    input  wire [31:0] dmem_rdata,
    input  wire        dmem_ready,

    output reg         trap
);
    localparam [1:0] ST_FETCH = 2'd0;
    localparam [1:0] ST_EXEC  = 2'd1;
    localparam [1:0] ST_MEM   = 2'd2;

    reg [1:0] state;
    reg [31:0] pc;
    reg [31:0] instr;
    reg [31:0] regs [0:31];
    reg [4:0]  load_rd;

    wire [6:0] opcode = instr[6:0];
    wire [4:0] rd     = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [4:0] rs1    = instr[19:15];
    wire [4:0] rs2    = instr[24:20];
    wire [6:0] funct7 = instr[31:25];

    wire [31:0] rs1_val = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
    wire [31:0] rs2_val = (rs2 == 5'd0) ? 32'd0 : regs[rs2];

    wire [31:0] imm_i = {{20{instr[31]}}, instr[31:20]};
    wire [31:0] imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};
    wire [31:0] imm_b = {{19{instr[31]}}, instr[31], instr[7],
                         instr[30:25], instr[11:8], 1'b0};
    wire [31:0] imm_u = {instr[31:12], 12'b0};
    wire [31:0] imm_j = {{11{instr[31]}}, instr[31], instr[19:12],
                         instr[20], instr[30:21], 1'b0};

    reg [31:0] alu_a;
    reg [31:0] alu_b;
    reg [31:0] alu_y;
    reg        take_branch;
    reg [31:0] next_pc;
    integer i;

    always @* begin
        alu_a = rs1_val;
        alu_b = (opcode == 7'b0010011) ? imm_i : rs2_val;
        alu_y = 32'd0;

        case (funct3)
            3'b000: alu_y = (funct7[5] && opcode == 7'b0110011) ? (alu_a - alu_b) : (alu_a + alu_b);
            3'b001: alu_y = alu_a << alu_b[4:0];
            3'b010: alu_y = ($signed(alu_a) < $signed(alu_b)) ? 32'd1 : 32'd0;
            3'b011: alu_y = (alu_a < alu_b) ? 32'd1 : 32'd0;
            3'b100: alu_y = alu_a ^ alu_b;
            3'b101: alu_y = funct7[5] ? ($signed(alu_a) >>> alu_b[4:0]) : (alu_a >> alu_b[4:0]);
            3'b110: alu_y = alu_a | alu_b;
            3'b111: alu_y = alu_a & alu_b;
            default: alu_y = 32'd0;
        endcase

        case (funct3)
            3'b000: take_branch = (rs1_val == rs2_val);
            3'b001: take_branch = (rs1_val != rs2_val);
            3'b100: take_branch = ($signed(rs1_val) < $signed(rs2_val));
            3'b101: take_branch = ($signed(rs1_val) >= $signed(rs2_val));
            3'b110: take_branch = (rs1_val < rs2_val);
            3'b111: take_branch = (rs1_val >= rs2_val);
            default: take_branch = 1'b0;
        endcase

        next_pc = pc + 32'd4;
        if (opcode == 7'b1100011 && take_branch)
            next_pc = pc + imm_b;
        else if (opcode == 7'b1101111)
            next_pc = pc + imm_j;
        else if (opcode == 7'b1100111)
            next_pc = (rs1_val + imm_i) & ~32'd1;
    end

    always @(posedge clk) begin
        if (!resetn) begin
            state <= ST_FETCH;
            pc <= 32'd0;
            instr <= 32'd0;
            imem_valid <= 1'b1;
            imem_addr <= 32'd0;
            dmem_valid <= 1'b0;
            dmem_we <= 1'b0;
            dmem_addr <= 32'd0;
            dmem_wdata <= 32'd0;
            load_rd <= 5'd0;
            trap <= 1'b0;
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'd0;
        end else begin
            regs[0] <= 32'd0;
            imem_valid <= 1'b0;
            dmem_valid <= 1'b0;
            dmem_we <= 1'b0;

            case (state)
                ST_FETCH: begin
                    imem_valid <= 1'b1;
                    imem_addr <= pc;
                    instr <= imem_rdata;
                    state <= ST_EXEC;
                end

                ST_EXEC: begin
                    case (opcode)
                        7'b0110011, 7'b0010011: begin
                            if (rd != 5'd0)
                                regs[rd] <= alu_y;
                            pc <= pc + 32'd4;
                            state <= ST_FETCH;
                        end

                        7'b0110111: begin
                            if (rd != 5'd0)
                                regs[rd] <= imm_u;
                            pc <= pc + 32'd4;
                            state <= ST_FETCH;
                        end

                        7'b0010111: begin
                            if (rd != 5'd0)
                                regs[rd] <= pc + imm_u;
                            pc <= pc + 32'd4;
                            state <= ST_FETCH;
                        end

                        7'b1101111, 7'b1100111: begin
                            if (rd != 5'd0)
                                regs[rd] <= pc + 32'd4;
                            pc <= next_pc;
                            state <= ST_FETCH;
                        end

                        7'b1100011: begin
                            pc <= next_pc;
                            state <= ST_FETCH;
                        end

                        7'b0000011: begin
                            dmem_valid <= 1'b1;
                            dmem_we <= 1'b0;
                            dmem_addr <= rs1_val + imm_i;
                            load_rd <= rd;
                            state <= ST_MEM;
                        end

                        7'b0100011: begin
                            dmem_valid <= 1'b1;
                            dmem_we <= 1'b1;
                            dmem_addr <= rs1_val + imm_s;
                            dmem_wdata <= rs2_val;
                            if (dmem_ready) begin
                                pc <= pc + 32'd4;
                                state <= ST_FETCH;
                            end
                        end

                        default: begin
                            trap <= 1'b1;
                            state <= ST_FETCH;
                        end
                    endcase
                end

                ST_MEM: begin
                    dmem_valid <= 1'b1;
                    dmem_we <= 1'b0;
                    if (dmem_ready) begin
                        if (load_rd != 5'd0)
                            regs[load_rd] <= dmem_rdata;
                        pc <= pc + 32'd4;
                        state <= ST_FETCH;
                    end
                end

                default: state <= ST_FETCH;
            endcase
        end
    end
endmodule
