//==============================================================================
// Unit Testbench for ALU
// Tests all ALU operations and flag generation
//==============================================================================

`timescale 1ns / 1ps

module ALUTestbench;

    reg  [31:0] operand_a, operand_b;
    reg  [4:0]  alu_control;
    wire [31:0] alu_result;
    wire        zero_flag, overflow_flag, less_than_flag;
    
    ALU alu_inst (
        .operand_a(operand_a),
        .operand_b(operand_b),
        .alu_control(alu_control),
        .alu_result(alu_result),
        .zero_flag(zero_flag),
        .overflow_flag(overflow_flag),
        .less_than_flag(less_than_flag)
    );
    
    initial begin
        $display("=== ALU Unit Test ===\n");
        
        // Test ADD
        $display("Test: ADD");
        operand_a = 32'h00000010;
        operand_b = 32'h00000020;
        alu_control = 5'b00000;  // ADD
        #10;
        $display("Result: 0x%08h (Expected: 0x00000030), Zero: %b", alu_result, zero_flag);
        
        // Test SUB
        $display("\nTest: SUB");
        operand_a = 32'h00000030;
        operand_b = 32'h00000010;
        alu_control = 5'b00001;  // SUB
        #10;
        $display("Result: 0x%08h (Expected: 0x00000020), Zero: %b", alu_result, zero_flag);
        
        // Test AND
        $display("\nTest: AND");
        operand_a = 32'hFFFF0000;
        operand_b = 32'h00FF00FF;
        alu_control = 5'b00100;  // AND
        #10;
        $display("Result: 0x%08h (Expected: 0x00FF0000)", alu_result);
        
        // Test OR
        $display("\nTest: OR");
        operand_a = 32'hFFFF0000;
        operand_b = 32'h0000FFFF;
        alu_control = 5'b00011;  // OR
        #10;
        $display("Result: 0x%08h (Expected: 0xFFFFFFFF)", alu_result);
        
        // Test XOR
        $display("\nTest: XOR");
        operand_a = 32'hAAAAAAAA;
        operand_b = 32'h55555555;
        alu_control = 5'b00010;  // XOR
        #10;
        $display("Result: 0x%08h (Expected: 0xFFFFFFFF)", alu_result);
        
        // Test SLL
        $display("\nTest: SLL");
        operand_a = 32'h00000001;
        operand_b = 32'h00000004;  // Shift by 4
        alu_control = 5'b00101;  // SLL
        #10;
        $display("Result: 0x%08h (Expected: 0x00000010)", alu_result);
        
        // Test SRL
        $display("\nTest: SRL");
        operand_a = 32'h00000100;
        operand_b = 32'h00000004;  // Shift by 4
        alu_control = 5'b00110;  // SRL
        #10;
        $display("Result: 0x%08h (Expected: 0x00000010)", alu_result);
        
        // Test SRA (arithmetic shift)
        $display("\nTest: SRA");
        operand_a = 32'h80000000;
        operand_b = 32'h00000004;  // Shift by 4
        alu_control = 5'b00111;  // SRA
        #10;
        $display("Result: 0x%08h (Expected: 0xF8000000)", alu_result);
        
        // Test SLT (Set Less Than)
        $display("\nTest: SLT");
        operand_a = 32'hFFFFFFFF;  // -1
        operand_b = 32'h00000001;
        alu_control = 5'b01000;  // SLT
        #10;
        $display("Result: 0x%08h (Expected: 0x00000001), LT: %b", alu_result, less_than_flag);
        
        // Test Zero flag
        $display("\nTest: Zero Flag");
        operand_a = 32'h00000010;
        operand_b = 32'h00000010;
        alu_control = 5'b00001;  // SUB (should result in 0)
        #10;
        $display("Result: 0x%08h, Zero Flag: %b (Expected: 1)", alu_result, zero_flag);
        
        $display("\n=== ALU Test Complete ===");
        $finish;
    end

endmodule
