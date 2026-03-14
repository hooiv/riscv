//==============================================================================
// Memory Interface
// Provides instruction and data memory access with multiple word sizes
// Production-grade memory controller
//==============================================================================

module MemoryInterface (
    input         clk,
    input         rst_n,
    
    // Instruction memory interface
    input  [31:0] instr_addr,       // Instruction address
    output [31:0] instr_data,       // Instruction data
    
    // Data memory interface
    input  [31:0] data_addr,        // Data address
    input  [31:0] write_data,       // Data to write
    input         mem_read,         // Read enable
    input         mem_write,        // Write enable
    input  [1:0]  mem_size,         // 00=byte, 01=half, 10=word, 11=reserved
    output [31:0] read_data         // Data read from memory
);

    // Memory arrays - 4KB each (1024 words)
    reg [31:0] instr_mem [0:1023];
    reg [31:0] data_mem [0:1023];

    // Initialize instruction memory with test program
    initial begin
        // Test program: Simple arithmetic and memory operations
        // You can modify this with your test program
        instr_mem[0] = 32'h00810393;  // addi x7, x2, 8
        instr_mem[1] = 32'h00F10413;  // addi x8, x2, 15
        instr_mem[2] = 32'h00840433;  // add x8, x8, x8
        instr_mem[3] = 32'h00208533;  // add x10, x1, x2
        // ... more instructions can be added
        
        // Initialize rest to NOPs (addi x0, x0, 0)
        for (int i = 4; i < 1024; i = i + 1)
            instr_mem[i] = 32'h0;
    end

    // Instruction memory read (combinational)
    assign instr_data = instr_mem[instr_addr[11:2]];

    // Data memory write
    always @(posedge clk) begin
        if (mem_write) begin
            case (mem_size)
                2'b00: begin  // Byte write
                    case (data_addr[1:0])
                        2'b00: data_mem[data_addr[11:2]][7:0]   <= write_data[7:0];
                        2'b01: data_mem[data_addr[11:2]][15:8]  <= write_data[7:0];
                        2'b10: data_mem[data_addr[11:2]][23:16] <= write_data[7:0];
                        2'b11: data_mem[data_addr[11:2]][31:24] <= write_data[7:0];
                    endcase
                end
                2'b01: begin  // Halfword write
                    case (data_addr[1])
                        1'b0: data_mem[data_addr[11:2]][15:0]  <= write_data[15:0];
                        1'b1: data_mem[data_addr[11:2]][31:16] <= write_data[15:0];
                    endcase
                end
                2'b10: begin  // Word write
                    data_mem[data_addr[11:2]] <= write_data;
                end
            endcase
        end
    end

    // Data memory read (combinational with endianness handling)
    wire [31:0] mem_word = data_mem[data_addr[11:2]];
    wire [15:0] mem_half = data_addr[1] ? mem_word[31:16] : mem_word[15:0];
    wire [7:0]  mem_byte = mem_word[7 + (data_addr[1:0] << 3) -: 8];

    assign read_data = (mem_size == 2'b00) ? {{24{mem_byte[7]}}, mem_byte} :
                       (mem_size == 2'b01) ? {{16{mem_half[15]}}, mem_half} :
                       mem_word;

endmodule
