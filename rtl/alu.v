//==============================================================================
// Arithmetic and Logic Unit (ALU)
// Production-grade 32-bit ALU supporting RV32I base instruction set
//==============================================================================

module ALU (
    input  [31:0] operand_a,        // First operand
    input  [31:0] operand_b,        // Second operand
    input  [4:0]  alu_control,      // ALU operation select
    output [31:0] alu_result,       // ALU result
    output        zero_flag,        // Zero flag for branch comparisons
    output        overflow_flag,    // Overflow detection
    output        less_than_flag    // Less than flag (signed)
);

    // ALU Control Encoding
    localparam ADD   = 5'b00000;    // Add
    localparam SUB   = 5'b00001;    // Subtract
    localparam XOR   = 5'b00010;    // XOR
    localparam OR    = 5'b00011;    // OR
    localparam AND   = 5'b00100;    // AND
    localparam SLL   = 5'b00101;    // Shift Left Logical
    localparam SRL   = 5'b00110;    // Shift Right Logical
    localparam SRA   = 5'b00111;    // Shift Right Arithmetic
    localparam SLT   = 5'b01000;    // Set Less Than (signed)
    localparam SLTU  = 5'b01001;    // Set Less Than Unsigned

    wire [32:0] add_result;         // 33-bit for overflow detection
    wire [32:0] sub_result;
    wire [31:0] shift_result;
    wire signed [31:0] signed_a;
    wire signed [31:0] signed_b;
    wire        less_than_signed;

    // Signed interpretation for signed operations
    assign signed_a = $signed(operand_a);
    assign signed_b = $signed(operand_b);

    // Arithmetic operations with overflow detection
    assign add_result = {1'b0, operand_a} + {1'b0, operand_b};
    assign sub_result = {1'b0, operand_a} - {1'b0, operand_b};

    // Shift operations
    wire [4:0] shamt = operand_b[4:0];  // Shift amount
    assign shift_result = (alu_control == SLL) ? (operand_a << shamt) :
                          (alu_control == SRL) ? (operand_a >> shamt) :
                          (alu_control == SRA) ? (signed_a >>> shamt) : 32'h0;

    // Less than comparisons
    assign less_than_signed = signed_a < signed_b;
    wire less_than_unsigned = operand_a < operand_b;

    // Primary ALU output multiplexer
    assign alu_result = (alu_control == ADD)  ? add_result[31:0] :
                        (alu_control == SUB)  ? sub_result[31:0] :
                        (alu_control == AND)  ? (operand_a & operand_b) :
                        (alu_control == OR)   ? (operand_a | operand_b) :
                        (alu_control == XOR)  ? (operand_a ^ operand_b) :
                        (alu_control == SLL)  ? shift_result :
                        (alu_control == SRL)  ? shift_result :
                        (alu_control == SRA)  ? shift_result :
                        (alu_control == SLT)  ? {31'b0, less_than_signed} :
                        (alu_control == SLTU) ? {31'b0, less_than_unsigned} :
                        32'h0;

    // Flag outputs
    assign zero_flag = (alu_result == 32'h0);
    assign overflow_flag = (alu_control == ADD) ? (add_result[32] ^ add_result[31]) :
                           (alu_control == SUB) ? (sub_result[32] ^ sub_result[31]) :
                           1'b0;
    assign less_than_flag = less_than_signed;

endmodule
