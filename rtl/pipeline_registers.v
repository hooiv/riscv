//==============================================================================
// Pipeline Registers
// Stores decoded instruction and data between pipeline stages
// Critical for maintaining pipeline state and correctness
//==============================================================================

// IF/ID Pipeline Register
module PipelineReg_IF_ID (
    input         clk,
    input         rst_n,
    input         stall,           // Stall signal
    input         flush,           // Flush signal
    input  [31:0] instr_in,        // Instruction
    input  [31:0] pc_in,           // Program counter
    output [31:0] instr_out,
    output [31:0] pc_out
);

    reg [31:0] instr_reg, pc_reg;

    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            instr_reg <= 32'h0;
            pc_reg <= 32'h0;
        end
        else if (flush) begin
            instr_reg <= 32'h0;  // NOP
            pc_reg <= 32'h0;
        end
        else if (~stall) begin
            instr_reg <= instr_in;
            pc_reg <= pc_in;
        end
    end

    assign instr_out = instr_reg;
    assign pc_out = pc_reg;

endmodule


// ID/EX Pipeline Register
module PipelineReg_ID_EX (
    input         clk,
    input         rst_n,
    input         stall,
    input         flush,
    
    // Input signals from ID stage
    input  [31:0] pc_in,
    input  [31:0] instr_in,
    input  [4:0]  rs1_addr_in,
    input  [4:0]  rs2_addr_in,
    input  [4:0]  rd_addr_in,
    input  [31:0] rs1_data_in,
    input  [31:0] rs2_data_in,
    input  [31:0] imm_in,
    input  [4:0]  alu_control_in,
    input         alu_src2_sel_in,
    input  [1:0]  wb_sel_in,
    input         reg_write_in,
    input         mem_read_in,
    input         mem_write_in,
    input  [1:0]  mem_size_in,
    input         is_branch_in,
    input  [2:0]  branch_type_in,
    input         is_jump_in,
    
    // Output signals to EX stage
    output [31:0] pc_out,
    output [31:0] instr_out,
    output [4:0]  rs1_addr_out,
    output [4:0]  rs2_addr_out,
    output [4:0]  rd_addr_out,
    output [31:0] rs1_data_out,
    output [31:0] rs2_data_out,
    output [31:0] imm_out,
    output [4:0]  alu_control_out,
    output        alu_src2_sel_out,
    output [1:0]  wb_sel_out,
    output        reg_write_out,
    output        mem_read_out,
    output        mem_write_out,
    output [1:0]  mem_size_out,
    output        is_branch_out,
    output [2:0]  branch_type_out,
    output        is_jump_out
);

    reg [31:0] pc_reg, instr_reg;
    reg [4:0]  rs1_addr_reg, rs2_addr_reg, rd_addr_reg;
    reg [31:0] rs1_data_reg, rs2_data_reg, imm_reg;
    reg [4:0]  alu_control_reg;
    reg         alu_src2_sel_reg;
    reg [1:0]  wb_sel_reg;
    reg         reg_write_reg, mem_read_reg, mem_write_reg;
    reg [1:0]  mem_size_reg;
    reg         is_branch_reg;
    reg [2:0]  branch_type_reg;
    reg         is_jump_reg;

    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            pc_reg          <= 32'h0;
            instr_reg       <= 32'h0;
            rs1_addr_reg    <= 5'h0;
            rs2_addr_reg    <= 5'h0;
            rd_addr_reg     <= 5'h0;
            rs1_data_reg    <= 32'h0;
            rs2_data_reg    <= 32'h0;
            imm_reg         <= 32'h0;
            alu_control_reg <= 5'h0;
            alu_src2_sel_reg<= 1'b0;
            wb_sel_reg      <= 2'h0;
            reg_write_reg   <= 1'b0;
            mem_read_reg    <= 1'b0;
            mem_write_reg   <= 1'b0;
            mem_size_reg    <= 2'h0;
            is_branch_reg   <= 1'b0;
            branch_type_reg <= 3'h0;
            is_jump_reg     <= 1'b0;
        end
        else if (flush) begin
            alu_control_reg <= 5'h0;
            alu_src2_sel_reg<= 1'b0;
            reg_write_reg   <= 1'b0;
            mem_read_reg    <= 1'b0;
            mem_write_reg   <= 1'b0;
            is_branch_reg   <= 1'b0;
            is_jump_reg     <= 1'b0;
        end
        else if (~stall) begin
            pc_reg          <= pc_in;
            instr_reg       <= instr_in;
            rs1_addr_reg    <= rs1_addr_in;
            rs2_addr_reg    <= rs2_addr_in;
            rd_addr_reg     <= rd_addr_in;
            rs1_data_reg    <= rs1_data_in;
            rs2_data_reg    <= rs2_data_in;
            imm_reg         <= imm_in;
            alu_control_reg <= alu_control_in;
            alu_src2_sel_reg<= alu_src2_sel_in;
            wb_sel_reg      <= wb_sel_in;
            reg_write_reg   <= reg_write_in;
            mem_read_reg    <= mem_read_in;
            mem_write_reg   <= mem_write_in;
            mem_size_reg    <= mem_size_in;
            is_branch_reg   <= is_branch_in;
            branch_type_reg <= branch_type_in;
            is_jump_reg     <= is_jump_in;
        end
    end

    assign pc_out = pc_reg;
    assign instr_out = instr_reg;
    assign rs1_addr_out = rs1_addr_reg;
    assign rs2_addr_out = rs2_addr_reg;
    assign rd_addr_out = rd_addr_reg;
    assign rs1_data_out = rs1_data_reg;
    assign rs2_data_out = rs2_data_reg;
    assign imm_out = imm_reg;
    assign alu_control_out = alu_control_reg;
    assign alu_src2_sel_out = alu_src2_sel_reg;
    assign wb_sel_out = wb_sel_reg;
    assign reg_write_out = reg_write_reg;
    assign mem_read_out = mem_read_reg;
    assign mem_write_out = mem_write_reg;
    assign mem_size_out = mem_size_reg;
    assign is_branch_out = is_branch_reg;
    assign branch_type_out = branch_type_reg;
    assign is_jump_out = is_jump_reg;

endmodule


// EX/MEM Pipeline Register
module PipelineReg_EX_MEM (
    input         clk,
    input         rst_n,
    
    input  [31:0] pc_in,
    input  [31:0] alu_result_in,
    input  [31:0] rs2_data_in,
    input  [4:0]  rd_addr_in,
    input         reg_write_in,
    input         mem_read_in,
    input         mem_write_in,
    input  [1:0]  mem_size_in,
    input  [1:0]  wb_sel_in,
    input         branch_taken_in,
    input  [31:0] branch_target_in,
    
    output [31:0] pc_out,
    output [31:0] alu_result_out,
    output [31:0] rs2_data_out,
    output [4:0]  rd_addr_out,
    output        reg_write_out,
    output        mem_read_out,
    output        mem_write_out,
    output [1:0]  mem_size_out,
    output [1:0]  wb_sel_out,
    output        branch_taken_out,
    output [31:0] branch_target_out
);

    reg [31:0] pc_reg, alu_result_reg, rs2_data_reg;
    reg [4:0]  rd_addr_reg;
    reg         reg_write_reg, mem_read_reg, mem_write_reg;
    reg [1:0]  mem_size_reg, wb_sel_reg;
    reg         branch_taken_reg;
    reg [31:0] branch_target_reg;

    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            pc_reg          <= 32'h0;
            alu_result_reg  <= 32'h0;
            rs2_data_reg    <= 32'h0;
            rd_addr_reg     <= 5'h0;
            reg_write_reg   <= 1'b0;
            mem_read_reg    <= 1'b0;
            mem_write_reg   <= 1'b0;
            mem_size_reg    <= 2'h0;
            wb_sel_reg      <= 2'h0;
            branch_taken_reg<= 1'b0;
            branch_target_reg<= 32'h0;
        end
        else begin
            pc_reg          <= pc_in;
            alu_result_reg  <= alu_result_in;
            rs2_data_reg    <= rs2_data_in;
            rd_addr_reg     <= rd_addr_in;
            reg_write_reg   <= reg_write_in;
            mem_read_reg    <= mem_read_in;
            mem_write_reg   <= mem_write_in;
            mem_size_reg    <= mem_size_in;
            wb_sel_reg      <= wb_sel_in;
            branch_taken_reg<= branch_taken_in;
            branch_target_reg<= branch_target_in;
        end
    end

    assign pc_out = pc_reg;
    assign alu_result_out = alu_result_reg;
    assign rs2_data_out = rs2_data_reg;
    assign rd_addr_out = rd_addr_reg;
    assign reg_write_out = reg_write_reg;
    assign mem_read_out = mem_read_reg;
    assign mem_write_out = mem_write_reg;
    assign mem_size_out = mem_size_reg;
    assign wb_sel_out = wb_sel_reg;
    assign branch_taken_out = branch_taken_reg;
    assign branch_target_out = branch_target_reg;

endmodule


// MEM/WB Pipeline Register
module PipelineReg_MEM_WB (
    input         clk,
    input         rst_n,
    
    input  [31:0] alu_result_in,
    input  [31:0] mem_data_in,
    input  [31:0] pc_plus_4_in,
    input  [4:0]  rd_addr_in,
    input         reg_write_in,
    input  [1:0]  wb_sel_in,
    
    output [31:0] alu_result_out,
    output [31:0] mem_data_out,
    output [31:0] pc_plus_4_out,
    output [4:0]  rd_addr_out,
    output        reg_write_out,
    output [1:0]  wb_sel_out
);

    reg [31:0] alu_result_reg, mem_data_reg, pc_plus_4_reg;
    reg [4:0]  rd_addr_reg;
    reg         reg_write_reg;
    reg [1:0]  wb_sel_reg;

    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            alu_result_reg <= 32'h0;
            mem_data_reg   <= 32'h0;
            pc_plus_4_reg  <= 32'h0;
            rd_addr_reg    <= 5'h0;
            reg_write_reg  <= 1'b0;
            wb_sel_reg     <= 2'h0;
        end
        else begin
            alu_result_reg <= alu_result_in;
            mem_data_reg   <= mem_data_in;
            pc_plus_4_reg  <= pc_plus_4_in;
            rd_addr_reg    <= rd_addr_in;
            reg_write_reg  <= reg_write_in;
            wb_sel_reg     <= wb_sel_in;
        end
    end

    assign alu_result_out = alu_result_reg;
    assign mem_data_out = mem_data_reg;
    assign pc_plus_4_out = pc_plus_4_reg;
    assign rd_addr_out = rd_addr_reg;
    assign reg_write_out = reg_write_reg;
    assign wb_sel_out = wb_sel_reg;

endmodule
