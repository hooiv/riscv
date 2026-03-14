//==============================================================================
// Control Unit
// Decodes RV32I instructions and generates control signals
// Supports: ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU (R-type)
//           ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI (I-type)
//           LW, SW (Load/Store)
//           BEQ, BNE, BLT, BGE, BLTU, BGEU (Branch)
//           JAL, JALR (Jump)
//==============================================================================

module ControlUnit (
    input  [31:0] instruction,      // 32-bit instruction
    
    // Data path control signals
    output [4:0]  alu_control,      // ALU operation select
    output        alu_src2_sel,     // ALU source 2 select (0=reg, 1=imm)
    output [1:0]  wb_sel,           // Write-back mux selector
    output        reg_write,        // Register write enable
    
    // Memory control signals
    output        mem_read,         // Memory read enable
    output        mem_write,        // Memory write enable
    output [1:0]  mem_size,         // Memory access size (00=word)
    
    // Branch control signals
    output        branch_taken,     // Branch/jump taken signal
    output [2:0]  branch_type,      // Branch type for comparison
    output        is_branch,        // Is instruction a branch
    output        is_jump,          // Is instruction a jump (JAL/JALR)
    output        is_jalr,          // Is instruction JALR
    
    // Pipeline control
    output        illegal_instr     // Illegal instruction flag
);

    // Instruction fields
    wire [6:0] opcode = instruction[6:0];
    wire [4:0] rd = instruction[11:7];
    wire [2:0] funct3 = instruction[14:12];
    wire [6:0] funct7 = instruction[31:25];
    wire [11:0] imm_i = instruction[31:20];

    // ALU Control Encoding
    localparam ALU_ADD   = 5'b00000;
    localparam ALU_SUB   = 5'b00001;
    localparam ALU_XOR   = 5'b00010;
    localparam ALU_OR    = 5'b00011;
    localparam ALU_AND   = 5'b00100;
    localparam ALU_SLL   = 5'b00101;
    localparam ALU_SRL   = 5'b00110;
    localparam ALU_SRA   = 5'b00111;
    localparam ALU_SLT   = 5'b01000;
    localparam ALU_SLTU  = 5'b01001;

    // Branch type encoding
    localparam BR_EQ   = 3'b000;
    localparam BR_NE   = 3'b001;
    localparam BR_LT   = 3'b010;
    localparam BR_GE   = 3'b011;
    localparam BR_LTU  = 3'b100;
    localparam BR_GEU  = 3'b101;

    // Instruction opcodes
    localparam OP_TYPE  = 7'b0110011;  // R-type
    localparam OP_IMM   = 7'b0010011;  // I-type
    localparam OP_LOAD  = 7'b0000011;  // Load
    localparam OP_STORE = 7'b0100011;  // Store
    localparam OP_BRANCH= 7'b1100011;  // Branch
    localparam OP_JAL   = 7'b1101111;  // JAL
    localparam OP_JALR  = 7'b1100111;  // JALR

    // Decode logic for R-type instructions
    wire is_r_type = (opcode == OP_TYPE);
    wire is_add_sub = is_r_type && funct3 == 3'b000;
    wire is_sll = is_r_type && funct3 == 3'b001;
    wire is_slt = is_r_type && funct3 == 3'b010;
    wire is_sltu = is_r_type && funct3 == 3'b011;
    wire is_xor = is_r_type && funct3 == 3'b100;
    wire is_sr = is_r_type && funct3 == 3'b101;
    wire is_or = is_r_type && funct3 == 3'b110;
    wire is_and = is_r_type && funct3 == 3'b111;

    // Decode logic for I-type instructions
    wire is_i_type = (opcode == OP_IMM);
    wire is_addi = is_i_type && funct3 == 3'b000;
    wire is_slli = is_i_type && funct3 == 3'b001;
    wire is_slti = is_i_type && funct3 == 3'b010;
    wire is_sltiu = is_i_type && funct3 == 3'b011;
    wire is_xori = is_i_type && funct3 == 3'b100;
    wire is_sri = is_i_type && funct3 == 3'b101;
    wire is_ori = is_i_type && funct3 == 3'b110;
    wire is_andi = is_i_type && funct3 == 3'b111;

    // Load/Store decode
    wire is_load = (opcode == OP_LOAD);
    wire is_store = (opcode == OP_STORE);

    // Branch decode
    wire is_b_type = (opcode == OP_BRANCH);
    wire is_beq = is_b_type && funct3 == 3'b000;
    wire is_bne = is_b_type && funct3 == 3'b001;
    wire is_blt = is_b_type && funct3 == 3'b100;
    wire is_bge = is_b_type && funct3 == 3'b101;
    wire is_bltu = is_b_type && funct3 == 3'b110;
    wire is_bgeu = is_b_type && funct3 == 3'b111;

    // Jump decode
    wire is_jal = (opcode == OP_JAL);
    wire is_jalr_instr = (opcode == OP_JALR);

    // ALU control generation
    assign alu_control = is_add_sub ? (funct7[5] ? ALU_SUB : ALU_ADD) :
                         is_sll ? ALU_SLL :
                         is_slt ? ALU_SLT :
                         is_sltu ? ALU_SLTU :
                         is_xor ? ALU_XOR :
                         is_sr ? (funct7[5] ? ALU_SRA : ALU_SRL) :
                         is_or ? ALU_OR :
                         is_and ? ALU_AND :
                         is_addi ? ALU_ADD :
                         is_slli ? ALU_SLL :
                         is_slti ? ALU_SLT :
                         is_sltiu ? ALU_SLTU :
                         is_xori ? ALU_XOR :
                         is_sri ? (imm_i[10] ? ALU_SRA : ALU_SRL) :
                         is_ori ? ALU_OR :
                         is_andi ? ALU_AND :
                         is_load ? ALU_ADD :  // For address calculation
                         is_store ? ALU_ADD : // For address calculation
                         ALU_ADD;

    // ALU source 2 select
    assign alu_src2_sel = is_i_type || is_load || is_store ? 1'b1 : 1'b0;

    // Register write enable
    assign reg_write = (is_r_type || is_i_type || is_load || is_jal || is_jalr_instr) && (rd != 5'b0);

    // Write-back mux select (00=ALU, 01=Memory, 10=PC+4)
    assign wb_sel = is_load ? 2'b01 :
                    (is_jal || is_jalr_instr) ? 2'b10 :
                    2'b00;

    // Memory control
    assign mem_read = is_load;
    assign mem_write = is_store;
    assign mem_size = funct3[1:0];  // For word operations: 2'b10

    // Branch control
    assign is_branch = is_b_type;
    assign is_jump = is_jal || is_jalr_instr;
    assign is_jalr = is_jalr_instr;
    assign branch_type = is_beq ? BR_EQ :
                         is_bne ? BR_NE :
                         is_blt ? BR_LT :
                         is_bge ? BR_GE :
                         is_bltu ? BR_LTU :
                         is_bgeu ? BR_GEU :
                         3'b000;
    assign branch_taken = 1'b0;  // Computed in decode stage

    // Illegal instruction detection
    assign illegal_instr = ~(is_r_type || is_i_type || is_load || is_store || 
                            is_b_type || is_jal || is_jalr_instr);

endmodule
