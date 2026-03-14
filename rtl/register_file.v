//==============================================================================
// Register File
// 32 x 32-bit RISC-V registers with dual-read, single-write ports
// Production-grade implementation with reset capability
//==============================================================================

module RegisterFile (
    input         clk,              // Clock
    input         rst_n,            // Active-low reset
    input  [4:0]  rs1_addr,         // Source register 1 address
    input  [4:0]  rs2_addr,         // Source register 2 address
    input  [4:0]  rd_addr,          // Destination register address
    input  [31:0] write_data,       // Data to write
    input         write_enable,     // Write enable signal
    output [31:0] rs1_data,         // Source register 1 data
    output [31:0] rs2_data          // Source register 2 data
);

    // 32-bit registers (x0 is hardwired to 0)
    reg [31:0] registers [0:31];
    integer i;

    // Combinational reads
    assign rs1_data = (rs1_addr == 5'b0) ? 32'h0 : registers[rs1_addr];
    assign rs2_data = (rs2_addr == 5'b0) ? 32'h0 : registers[rs2_addr];

    // Synchronous write and reset
    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            // Reset all registers to 0
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'h0;
        end
        else if (write_enable && rd_addr != 5'b0) begin
            // Write to register (skip x0 which is hardwired to 0)
            registers[rd_addr] <= write_data;
        end
    end

endmodule
