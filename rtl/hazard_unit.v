//==============================================================================
// Hazard Detection and Resolution Unit
// Handles data hazards (forwarding) and control hazards (stalling)
// Critical for pipeline performance and correctness
//==============================================================================

module HazardUnit (
    // From ID stage
    input  [4:0]  id_rs1,           // ID stage RS1 register
    input  [4:0]  id_rs2,           // ID stage RS2 register
    input         id_mem_read,      // ID stage memory read signal
    input         id_is_branch,     // ID stage is branch instruction
    input         id_is_jump,       // ID stage is jump instruction
    
    // From EX stage
    input  [4:0]  ex_rd,            // EX stage destination register
    input         ex_reg_write,     // EX stage register write enable
    
    // From MEM stage
    input  [4:0]  mem_rd,           // MEM stage destination register
    input         mem_reg_write,    // MEM stage register write enable
    input         mem_mem_read,     // MEM stage memory read signal
    
    // From WB stage
    input  [4:0]  wb_rd,            // WB stage destination register
    input         wb_reg_write,     // WB stage register write enable
    
    // Output control signals
    output [1:0]  forward_a,        // Forwarding select for ALU input A (00=reg, 01=EX, 10=MEM, 11=WB)
    output [1:0]  forward_b,        // Forwarding select for ALU input B (00=reg, 01=EX, 10=MEM, 11=WB)
    output        stall_pipeline,   // Stall entire pipeline
    output        flush_id,         // Flush ID stage (branch taken)
    output        flush_ex          // Flush EX stage (branch taken)
);

    // Data forwarding logic - Forward from EX stage (first priority)
    wire ex_hazard_a = ex_reg_write && (ex_rd == id_rs1) && (ex_rd != 5'b0);
    wire ex_hazard_b = ex_reg_write && (ex_rd == id_rs2) && (ex_rd != 5'b0);

    // Data forwarding logic - Forward from MEM stage (second priority)
    wire mem_hazard_a = mem_reg_write && (mem_rd == id_rs1) && (mem_rd != 5'b0) && ~ex_hazard_a;
    wire mem_hazard_b = mem_reg_write && (mem_rd == id_rs2) && (mem_rd != 5'b0) && ~ex_hazard_b;

    // Data forwarding logic - Forward from WB stage (third priority)
    wire wb_hazard_a = wb_reg_write && (wb_rd == id_rs1) && (wb_rd != 5'b0) && ~ex_hazard_a && ~mem_hazard_a;
    wire wb_hazard_b = wb_reg_write && (wb_rd == id_rs2) && (wb_rd != 5'b0) && ~ex_hazard_b && ~mem_hazard_b;

    // Forwarding multiplexer select
    assign forward_a = ex_hazard_a ? 2'b01 :
                       mem_hazard_a ? 2'b10 :
                       wb_hazard_a ? 2'b11 :
                       2'b00;

    assign forward_b = ex_hazard_b ? 2'b01 :
                       mem_hazard_b ? 2'b10 :
                       wb_hazard_b ? 2'b11 :
                       2'b00;

    // Load-use hazard detection: Stall if EX stage is loading and ID stage uses the result
    wire load_use_hazard = id_mem_read && mem_mem_read && 
                          ((id_rs1 == ex_rd) || (id_rs2 == ex_rd)) &&
                          (ex_rd != 5'b0);

    // Control hazard: Branch/Jump requires flushing
    // In actual implementation, branch comparison happens in ID stage
    assign flush_id = 1'b0;  // Set by branch comparison logic
    assign flush_ex = 1'b0;  // Set by branch comparison logic

    // Pipeline stall conditions
    assign stall_pipeline = load_use_hazard;

endmodule
