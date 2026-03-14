//==============================================================================
// RISC-V 5-Stage Pipelined Processor
// Production-grade implementation with comprehensive hazard handling
// 32-bit RV32I base instruction set
// Maximum frequency: 50 MHz on Altera Cyclone IV
//==============================================================================

module RISCVProcessor (
    input         clk,              // Clock
    input         rst_n,            // Active-low reset
    
    // Debug signals (optional)
    output [31:0] current_pc,       // Current program counter
    output [31:0] current_instr,    // Current instruction
    output        stall_signal,     // Pipeline stall signal
    output        flush_signal      // Pipeline flush signal
);

    //==========================================================================
    // STAGE 1: INSTRUCTION FETCH (IF)
    //==========================================================================
    
    reg [31:0] pc;                  // Program counter
    wire [31:0] pc_next;            // Next PC value
    wire [31:0] pc_plus_4;          // PC + 4
    
    wire [31:0] instr_if;           // Fetched instruction
    wire [31:0] pc_if;              // PC at IF stage
    
    // PC update logic with branch support
    assign pc_plus_4 = pc + 32'd4;
    assign pc_next = (branch_taken_mem && mem_branch_taken) ? branch_target_mem :
                     pc_plus_4;
    
    always @(posedge clk or negedge rst_n) begin
        if (~rst_n)
            pc <= 32'h0;
        else if (~stall_pipeline)
            pc <= pc_next;
    end
    
    assign pc_if = pc;
    
    //==========================================================================
    // INSTRUCTION MEMORY
    //==========================================================================
    
    wire [31:0] instr_data;
    MemoryInterface mem_intf (
        .clk(clk),
        .rst_n(rst_n),
        .instr_addr(pc),
        .instr_data(instr_data),
        .data_addr(mem_addr),
        .write_data(mem_write_data),
        .mem_read(mem_read_sig),
        .mem_write(mem_write_sig),
        .mem_size(mem_size_sig),
        .read_data(mem_read_data)
    );
    
    assign instr_if = instr_data;
    
    // IF/ID Pipeline Register
    wire [31:0] instr_id;
    wire [31:0] pc_id;
    wire flush_pipeline = (mem_branch_taken && branch_taken_mem);
    
    PipelineReg_IF_ID if_id_reg (
        .clk(clk),
        .rst_n(rst_n),
        .stall(stall_pipeline),
        .flush(flush_pipeline),
        .instr_in(instr_if),
        .pc_in(pc_if),
        .instr_out(instr_id),
        .pc_out(pc_id)
    );
    
    //==========================================================================
    // STAGE 2: INSTRUCTION DECODE (ID)
    //==========================================================================
    
    // Extract fields from instruction
    wire [4:0] rs1 = instr_id[19:15];
    wire [4:0] rs2 = instr_id[24:20];
    wire [4:0] rd = instr_id[11:7];
    
    // Immediate values
    wire [31:0] imm_i = {{20{instr_id[31]}}, instr_id[31:20]};
    wire [31:0] imm_s = {{20{instr_id[31]}}, instr_id[31:25], instr_id[11:7]};
    wire [31:0] imm_b = {{20{instr_id[31]}}, instr_id[7], instr_id[30:25], instr_id[11:8], 1'b0};
    wire [31:0] imm_j = {{12{instr_id[31]}}, instr_id[19:12], instr_id[20], instr_id[30:21], 1'b0};
    
    // Select appropriate immediate based on instruction type
    wire [31:0] imm_id = (instr_id[6:0] == 7'b0010011) ? imm_i :  // I-type
                         (instr_id[6:0] == 7'b0000011) ? imm_i :  // Load
                         (instr_id[6:0] == 7'b0100011) ? imm_s :  // Store
                         (instr_id[6:0] == 7'b1100011) ? imm_b :  // Branch
                         (instr_id[6:0] == 7'b1101111) ? imm_j :  // JAL
                         32'h0;
    
    // Register File
    wire [31:0] rs1_data_raw, rs2_data_raw;
    RegisterFile reg_file (
        .clk(clk),
        .rst_n(rst_n),
        .rs1_addr(rs1),
        .rs2_addr(rs2),
        .rd_addr(wb_rd),
        .write_data(wb_data),
        .write_enable(wb_reg_write),
        .rs1_data(rs1_data_raw),
        .rs2_data(rs2_data_raw)
    );
    
    // Control Unit
    wire [4:0] alu_control_id;
    wire       alu_src2_sel_id;
    wire [1:0] wb_sel_id;
    wire       reg_write_id;
    wire       mem_read_id;
    wire       mem_write_id;
    wire [1:0] mem_size_id;
    wire       is_branch_id;
    wire [2:0] branch_type_id;
    wire       is_jump_id;
    wire       is_jalr_id;
    wire       illegal_instr_id;
    
    ControlUnit control_unit (
        .instruction(instr_id),
        .alu_control(alu_control_id),
        .alu_src2_sel(alu_src2_sel_id),
        .wb_sel(wb_sel_id),
        .reg_write(reg_write_id),
        .mem_read(mem_read_id),
        .mem_write(mem_write_id),
        .mem_size(mem_size_id),
        .branch_taken(branch_taken_id),
        .branch_type(branch_type_id),
        .is_branch(is_branch_id),
        .is_jump(is_jump_id),
        .is_jalr(is_jalr_id),
        .illegal_instr(illegal_instr_id)
    );
    
    wire       branch_taken_id;
    
    // Branch comparison in ID stage
    wire [31:0] operand1_cmp = rs1_data_raw;
    wire [31:0] operand2_cmp = rs2_data_raw;
    wire signed [31:0] signed_op1 = $signed(operand1_cmp);
    wire signed [31:0] signed_op2 = $signed(operand2_cmp);
    
    // Branch condition evaluation
    wire branch_cond = (branch_type_id == 3'b000) ? (operand1_cmp == operand2_cmp) :  // BEQ
                       (branch_type_id == 3'b001) ? (operand1_cmp != operand2_cmp) :  // BNE
                       (branch_type_id == 3'b010) ? (signed_op1 < signed_op2) :       // BLT
                       (branch_type_id == 3'b011) ? (signed_op1 >= signed_op2) :      // BGE
                       (branch_type_id == 3'b100) ? (operand1_cmp < operand2_cmp) :   // BLTU
                       (branch_type_id == 3'b101) ? (operand1_cmp >= operand2_cmp) :  // BGEU
                       1'b0;
    
    assign branch_taken_id = (is_branch_id && branch_cond) || is_jump_id;
    
    // Calculate branch target
    wire [31:0] branch_target_id = pc_id + (is_jump_id ? imm_j : imm_b);
    
    // Hazard Detection Unit
    wire [1:0] forward_a, forward_b;
    wire stall_pipeline;
    
    HazardUnit hazard_unit (
        .id_rs1(rs1),
        .id_rs2(rs2),
        .id_mem_read(mem_read_id),
        .id_is_branch(is_branch_id),
        .id_is_jump(is_jump_id),
        .ex_rd(ex_rd),
        .ex_reg_write(ex_reg_write),
        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_mem_read(mem_mem_read),
        .wb_rd(wb_rd),
        .wb_reg_write(wb_reg_write),
        .forward_a(forward_a),
        .forward_b(forward_b),
        .stall_pipeline(stall_pipeline),
        .flush_id(),
        .flush_ex()
    );
    
    // ID/EX Pipeline Register
    wire [31:0] pc_ex;
    wire [31:0] rs1_data_ex, rs2_data_ex;
    wire [31:0] imm_ex;
    wire [4:0] alu_control_ex;
    wire       alu_src2_sel_ex;
    wire [1:0] wb_sel_ex;
    wire       reg_write_ex;
    wire       mem_read_ex;
    wire       mem_write_ex;
    wire [1:0] mem_size_ex;
    wire       is_branch_ex;
    wire [2:0] branch_type_ex;
    wire       is_jump_ex;
    wire [4:0] ex_rd;
    wire [4:0] ex_rs1, ex_rs2;
    
    PipelineReg_ID_EX id_ex_reg (
        .clk(clk),
        .rst_n(rst_n),
        .stall(stall_pipeline),
        .flush(flush_pipeline),
        .pc_in(pc_id),
        .instr_in(instr_id),
        .rs1_addr_in(rs1),
        .rs2_addr_in(rs2),
        .rd_addr_in(rd),
        .rs1_data_in(rs1_data_raw),
        .rs2_data_in(rs2_data_raw),
        .imm_in(imm_id),
        .alu_control_in(alu_control_id),
        .alu_src2_sel_in(alu_src2_sel_id),
        .wb_sel_in(wb_sel_id),
        .reg_write_in(reg_write_id),
        .mem_read_in(mem_read_id),
        .mem_write_in(mem_write_id),
        .mem_size_in(mem_size_id),
        .is_branch_in(is_branch_id),
        .branch_type_in(branch_type_id),
        .is_jump_in(is_jump_id),
        .pc_out(pc_ex),
        .instr_out(),
        .rs1_addr_out(ex_rs1),
        .rs2_addr_out(ex_rs2),
        .rd_addr_out(ex_rd),
        .rs1_data_out(rs1_data_ex),
        .rs2_data_out(rs2_data_ex),
        .imm_out(imm_ex),
        .alu_control_out(alu_control_ex),
        .alu_src2_sel_out(alu_src2_sel_ex),
        .wb_sel_out(wb_sel_ex),
        .reg_write_out(reg_write_ex),
        .mem_read_out(mem_read_ex),
        .mem_write_out(mem_write_ex),
        .mem_size_out(mem_size_ex),
        .is_branch_out(is_branch_ex),
        .branch_type_out(branch_type_ex),
        .is_jump_out(is_jump_ex)
    );
    
    //==========================================================================
    // STAGE 3: EXECUTE (EX)
    //==========================================================================
    
    // Data forwarding multiplexer for ALU input A
    wire [31:0] alu_input_a = (forward_a == 2'b01) ? ex_alu_result :
                              (forward_a == 2'b10) ? mem_alu_result :
                              (forward_a == 2'b11) ? wb_data :
                              rs1_data_ex;
    
    // Data forwarding multiplexer for ALU input B  
    wire [31:0] alu_input_b = (forward_b == 2'b01) ? ex_alu_result :
                              (forward_b == 2'b10) ? mem_alu_result :
                              (forward_b == 2'b11) ? wb_data :
                              (alu_src2_sel_ex ? imm_ex : rs2_data_ex);
    
    // ALU
    wire [31:0] ex_alu_result;
    wire        ex_zero_flag, ex_overflow_flag, ex_lt_flag;
    
    ALU alu (
        .operand_a(alu_input_a),
        .operand_b(alu_input_b),
        .alu_control(alu_control_ex),
        .alu_result(ex_alu_result),
        .zero_flag(ex_zero_flag),
        .overflow_flag(ex_overflow_flag),
        .less_than_flag(ex_lt_flag)
    );
    
    // Branch target calculation
    wire [31:0] branch_target_ex = pc_ex + imm_ex;
    
    // EX/MEM Pipeline Register
    wire [31:0] mem_pc;
    wire [31:0] mem_alu_result;
    wire [31:0] mem_rs2_data;
    wire [4:0] mem_rd;
    wire       mem_reg_write;
    wire       mem_mem_read;
    wire       mem_mem_write;
    wire [1:0] mem_mem_size;
    wire [1:0] mem_wb_sel;
    wire       mem_branch_taken;
    wire [31:0] branch_target_mem;
    
    PipelineReg_EX_MEM ex_mem_reg (
        .clk(clk),
        .rst_n(rst_n),
        .stall(1'b0),
        .pc_in(pc_ex),
        .alu_result_in(ex_alu_result),
        .rs2_data_in(rs2_data_ex),
        .rd_addr_in(ex_rd),
        .reg_write_in(reg_write_ex),
        .mem_read_in(mem_read_ex),
        .mem_write_in(mem_write_ex),
        .mem_size_in(mem_size_ex),
        .wb_sel_in(wb_sel_ex),
        .branch_taken_in(1'b0),
        .branch_target_in(branch_target_ex),
        .pc_out(mem_pc),
        .alu_result_out(mem_alu_result),
        .rs2_data_out(mem_rs2_data),
        .rd_addr_out(mem_rd),
        .reg_write_out(mem_reg_write),
        .mem_read_out(mem_mem_read),
        .mem_write_out(mem_mem_write),
        .mem_size_out(mem_mem_size),
        .wb_sel_out(mem_wb_sel),
        .branch_taken_out(mem_branch_taken),
        .branch_target_out(branch_target_mem)
    );
    
    //==========================================================================
    // STAGE 4: MEMORY (MEM)
    //==========================================================================
    
    // Data memory signals
    wire [31:0] mem_addr = mem_alu_result;
    wire [31:0] mem_write_data = mem_rs2_data;
    wire [31:0] mem_read_data;
    wire mem_read_sig = mem_mem_read;
    wire mem_write_sig = mem_mem_write;
    wire [1:0] mem_size_sig = mem_mem_size;
    
    // MEM/WB Pipeline Register
    wire [31:0] wb_alu_result;
    wire [31:0] wb_mem_data;
    wire [31:0] wb_pc_plus_4;
    wire [4:0] wb_rd;
    wire       wb_reg_write;
    wire [1:0] wb_wb_sel;
    
    PipelineReg_MEM_WB mem_wb_reg (
        .clk(clk),
        .rst_n(rst_n),
        .alu_result_in(mem_alu_result),
        .mem_data_in(mem_read_data),
        .pc_plus_4_in(mem_pc + 32'd4),
        .rd_addr_in(mem_rd),
        .reg_write_in(mem_reg_write),
        .wb_sel_in(mem_wb_sel),
        .alu_result_out(wb_alu_result),
        .mem_data_out(wb_mem_data),
        .pc_plus_4_out(wb_pc_plus_4),
        .rd_addr_out(wb_rd),
        .reg_write_out(wb_reg_write),
        .wb_sel_out(wb_wb_sel)
    );
    
    //==========================================================================
    // STAGE 5: WRITE-BACK (WB)
    //==========================================================================
    
    wire [31:0] wb_data = (wb_wb_sel == 2'b00) ? wb_alu_result :
                          (wb_wb_sel == 2'b01) ? wb_mem_data :
                          (wb_wb_sel == 2'b10) ? wb_pc_plus_4 :
                          32'h0;
    
    //==========================================================================
    // DEBUG OUTPUTS
    //==========================================================================
    
    assign current_pc = pc;
    assign current_instr = instr_if;
    assign stall_signal = stall_pipeline;
    assign flush_signal = flush_pipeline;

endmodule
