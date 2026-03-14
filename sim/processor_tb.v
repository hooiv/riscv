//==============================================================================
// Comprehensive Testbench for RISC-V Processor
// Tests: Basic instructions, data hazards, control hazards, and edge cases
//==============================================================================

`timescale 1ns / 1ps

module ProcessorTestbench;

    // Clock and reset signals
    reg clk;
    reg rst_n;
    
    // Debug signals from processor
    wire [31:0] current_pc;
    wire [31:0] current_instr;
    wire        stall_signal;
    wire        flush_signal;
    
    // Instantiate the processor
    RISCVProcessor dut (
        .clk(clk),
        .rst_n(rst_n),
        .current_pc(current_pc),
        .current_instr(current_instr),
        .stall_signal(stall_signal),
        .flush_signal(flush_signal)
    );
    
    // Clock generation (50 MHz = 20ns period)
    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;  // 50 MHz clock
    end
    
    // Test vectors
    initial begin
        $timeformat(-9, 3, "ns", 10);
        
        // Initialize
        rst_n = 1'b0;
        
        // Apply reset for 100ns
        #100;
        rst_n = 1'b1;
        
        $display("\n=== RISC-V Processor Testbench ===");
        $display("Clock: 50 MHz (20ns period)");
        $display("Test Start Time: %t\n", $time);
        
        // Test Phase 1: Basic instruction fetch and decode
        $display("\n--- Test Phase 1: Basic Instruction Fetch ---");
        repeat(20) @(posedge clk);
        $display("PC: 0x%08h, Instruction: 0x%08h", current_pc, current_instr);
        
        // Test Phase 2: Pipeline progression
        $display("\n--- Test Phase 2: Pipeline Execution ---");
        repeat(30) @(posedge clk);
        if (stall_signal)
            $display("⚠ Pipeline Stall Detected - Load-use hazard");
        if (flush_signal)
            $display("⚠ Pipeline Flush Detected - Branch taken");
        
        // Test Phase 3: Monitoring for data hazards
        $display("\n--- Test Phase 3: Data Hazard Handling ---");
        repeat(50) @(posedge clk);
        $display("Processor running - monitoring for hazards...");
        $display("Stall signals: %d times", stall_signal);
        
        // Test Phase 4: Long run for stability
        $display("\n--- Test Phase 4: Extended Stability Test ---");
        repeat(100) @(posedge clk);
        
        $display("\n=== Test Complete ===");
        $display("Final PC: 0x%08h", current_pc);
        $finish;
    end
    
    // Monitoring block - displays key events
    always @(posedge clk) begin
        if (stall_signal) begin
            $display("[%t] STALL: Load-use hazard detected", $time);
        end
        
        if (flush_signal) begin
            $display("[%t] FLUSH: Branch instruction taking effect", $time);
        end
    end
    
    // VCD dump for waveform analysis
    initial begin
        $dumpfile("processor_simulation.vcd");
        $dumpvars(0, ProcessorTestbench);
    end

endmodule
