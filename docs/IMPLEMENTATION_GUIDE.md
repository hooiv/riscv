# RISC-V Processor - Implementation Guide

## Quick Start

### 1. Directory Structure
```
rtl/              - All RTL Verilog files (synthesis-ready)
sim/              - Testbenches and simulation files
synth/            - Synthesis scripts and constraints
docs/             - Documentation and references
tools/            - Helper scripts
```

### 2. Compilation Order (for manual compilation via ModelSim)
```
1. rtl/alu.v
2. rtl/register_file.v
3. rtl/control_unit.v
4. rtl/hazard_unit.v
5. rtl/pipeline_registers.v
6. rtl/memory_interface.v
7. rtl/processor.v
8. sim/processor_tb.v
```

### 3. Synthesis with Quartus II

**Step 1: Create New Project**
```
File → New Project Wizard
  - Project Name: risc_processor
  - Directory: (choose synth directory)
  - Device: ep4ce40f23c6 (Cyclone IV)
```

**Step 2: Add Files**
```
Project → Add/Remove Files
  - Add all files from rtl/ directory
```

**Step 3: Set Top Entity**
```
Tools → Netlist Viewers → RTL Viewer
  - Right-click processor.v
  - Set as Top-Level Entity
```

**Step 4: Constraints**
```
Assignments → Constraints Files
  - Add: synth/constraints.sdc
```

**Step 5: Compile**
```
Processing → Start Compilation
  - Select: Compile - full/incremental
  - Duration: ~2-5 minutes for full compile
```

### 4. Simulation with ModelSim

**Compile Verilog**:
```bash
cd sim
vlog -work work ../rtl/*.v processor_tb.v
```

**Run Simulation**:
```bash
vsim -work work ProcessorTestbench
  - Type in VSIM console: run 2000ns
  - View waveforms: View → Waveform
```

---

## Key Design Decisions

### Why 5 Stages?
- **3 Stages**: Simple but low clock frequency (~25 MHz)
- **5 Stages**: Balanced - good frequency (50 MHz) and reasonable complexity ✅
- **7+ Stages**: High frequency but more complex hazard handling

### ALU in EX Stage
- Critical path is manageable: ALU + MUX ≈ 12-15 ns
- Alternatives: ALU in ID (slower ID) or ID+EX split (more complex)

### Early Branch Detection (ID Stage)
- **Benefit**: Reduces branch penalty from 3 to 2 cycles
- **Cost**: 1-2 ns added to ID stage (acceptable)
- **Best for**: 15-30% branches in code (typical)

### Three-Level Forwarding
Priority matters:
```
Level 1: EX stage forwarding (freshest data)
Level 2: MEM stage forwarding
Level 3: WB stage forwarding
Default: Register file read (stale)
```

---

## Module-by-Module Implementation

### ALU Module (`rtl/alu.v`)

**Operations** (controlled via `alu_control[4:0]`):
```
00000: ADD   - a + b
00001: SUB   - a - b
00010: XOR   - a ^ b
00011: OR    - a | b
00100: AND   - a & b
00101: SLL   - a << b[4:0]
00110: SRL   - a >> b[4:0] (logical)
00111: SRA   - a >> b[4:0] (arithmetic)
01000: SLT   - (a < b) ? 1 : 0 (signed)
01001: SLTU  - (a < b) ? 1 : 0 (unsigned)
```

**Flags**:
- `zero_flag`: True if result == 0
- `overflow_flag`: Signed overflow (add/sub only)
- `less_than_flag`: For branch comparisons

### Register File (`rtl/register_file.v`)

**RISC-V x Registers**:
```
x0:  zero    (hardwired to 0)
x1:  ra      (return address)
x2:  sp      (stack pointer)
x3:  gp      (global pointer)
x4:  tp      (thread pointer)
x5-x7:       (temporaries)
x8:  s0/fp   (saved / frame pointer)
x9:  s1      (saved)
x10-x11:     (args / return values)
x12-x17:     (args)
x18-x27:     (saved)
x28-x31:     (temporaries)
```

**Read/Write Timing**:
```
Combinational read:
  rs1_addr → rs1_data (same cycle)
  rs2_addr → rs2_data (same cycle)

Synchronous write:
  On rising clock edge, if write_enable:
    registers[rd_addr] ← write_data
```

### Control Unit (`rtl/control_unit.v`)

**Output Control Signals**:
```
alu_control[4:0]      - ALU operation (see table above)
alu_src2_sel          - 0: rs2, 1: immediate
wb_sel[1:0]           - 00: ALU, 01: memory, 10: PC+4
reg_write             - Enable register write-back
mem_read              - Enable memory read
mem_write             - Enable memory write
mem_size[1:0]         - 00: byte, 01: half, 10: word
is_branch             - Is branch instruction
is_jump               - Is JAL/JALR instruction
illegal_instr         - Invalid opcode
```

### Hazard Unit (`rtl/hazard_unit.v`)

**Implements**:
1. **Data forwarding**: From EX, MEM, WB stages
2. **Load-use detection**: Stalls on immediate use of load data
3. **Control flow**: Pipeline flush on branch

**Forwarding Logic**:
```
if (EX.rd == ID.rs1 && EX.reg_write):
    forward_a = 2'b01  // Use EX result
else if (MEM.rd == ID.rs1 && MEM.reg_write):
    forward_a = 2'b10  // Use MEM result
else if (WB.rd == ID.rs1 && WB.reg_write):
    forward_a = 2'b11  // Use WB result
else:
    forward_a = 2'b00  // Use register file
```

### Pipeline Registers

Each pipeline register transfers data and control signals:

#### IF/ID: Instruction + PC
```
instruction (32b)
pc (32b)
```

#### ID/EX: Operands + Immediates + Control
```
rs1_data, rs2_data (32b each)
rs1_addr, rs2_addr (5b each)
immediate (32b)
alu_control (5b)
alu_src2_sel (1b)
reg_write, mem_read, mem_write (1b each)
...and more
```

#### EX/MEM: ALU Result + Memory Address
```
alu_result (32b)
rs2_data (32b) - for store data
rd_addr (5b)
reg_write, mem_read, mem_write (1b each)
...and more
```

#### MEM/WB: Results → Register File
```
alu_result (32b)
memory_data (32b)
pc_plus_4 (32b)
rd_addr (5b)
reg_write (1b)
wb_sel (2b)
```

---

## Data Path Walkthrough: Example Instruction

### Example: ADD x1, x2, x3

#### Cycle 1: Fetch
```
PC = 0x00000000
IF Stage: Fetch instruction (0x00310033 = ADD x1, x2, x3)
Output to IF/ID register
```

#### Cycle 2: Decode
```
IF Stage: Fetch next instruction (PC = 0x00000004)
ID Stage:
  - Instruction = ADD x1, x2, x3
  - rs1 = x2 (register 2)
  - rs2 = x3 (register 3)
  - rd = x1 (register 1)
  - Control signals: alu_control=ADD, reg_write=1
  - Read operands: rs1_data = reg[2], rs2_data = reg[3]
Output to ID/EX register
```

#### Cycle 3: Execute
```
IF → Fetch PC+8
ID → Decode next instruction
EX Stage:
  - operand_a = rs1_data (from reg[2])
  - operand_b = rs2_data (from reg[3])
  - ALU performs: result = operand_a + operand_b
  - alu_result = result
Output to EX/MEM register
```

#### Cycle 4: Memory
```
IF → Fetch PC+12
ID → Decode next-next instruction
EX → Execute next instruction
MEM Stage:
  - alu_result from EX stage
  - No memory access needed (not a load/store)
  - Pass alu_result through
Output to MEM/WB register
```

#### Cycle 5: Write-back
```
WB Stage:
  - wb_sel = 2'b00 (select ALU result)
  - write_data = alu_result
  - reg_write = 1
  - Write to reg[1] (x1) on next clock edge
```

**Result**: x1 = x2 + x3 (after cycle 5)

---

## Advanced: Hazard Scenarios

### Scenario 1: Data Forwarding (ADD → ADD)
```
Cycle 1: ADD x1, x2, x3           (IF)
Cycle 2: ADD x1, x2, x3           (ID), next ADD x4, x1, x5 (IF)
Cycle 3: ADD x1, x2, x3           (EX), ADD x4, x1, x5 (ID)
         EX stage has alu_result for x1 (ADD output)
         ID stage reads x1 from register file (old data)
         Hazard unit detects: EX.rd (x1) == ID.rs1 (x1)
         Forwarding: forward_a = 2'b01 (use EX result)
Cycle 4: ADD x1, x2, x3           (MEM), ADD x4, x1, x5 (EX)
         EX stage gets alu_result from forwarding
         Result: ADD x4, x1, x5 executes with correct x1 value
```

**Outcome**: 0 stall cycles - instruction executes next cycle!

### Scenario 2: Load-Use Hazard (LW → ADD)
```
Cycle 1: LW x1, 0(sp)             (IF)
Cycle 2: LW x1, 0(sp)             (ID), ADD x4, x1, x5 (IF)
Cycle 3: LW x1, 0(sp)             (EX), ADD x4, x1, x5 (ID)
         Hazard unit detects:
           - EX instruction is load (mem_read=1)
           - ID instruction uses x1 (rs1=x1)
         Action: Stall pipeline
Cycle 4: LW x1, 0(sp)             (MEM), ADD x4, x1, x5 (ID), next (IF)
Cycle 5: LW x1, 0(sp)             (WB), ADD x4, x1, x5 (EX)
         Data forwarding from MEM stage supplies x1
         ADD executes with correct value
```

**Outcome**: 1 stall cycle required

### Scenario 3: Branch Resolution
```
Cycle 1: BEQ x1, x2, label        (IF)
Cycle 2: BEQ x1, x2, label        (ID), [next instr] (IF)
         ID stage compares x1 vs x2
         If equal: branch taken
         PC updated to branch_target
Cycle 3: BEQ x1, x2, label        (EX), [next instr] (ID-flushed to NOP)
         Pipeline flush signal asserted
Cycle 4: [branch target instr]    (IF), flush (ID-MEM-WB)
Cycle 5: [branch target instr]    (ID)
```

**Outcome**: 2-cycle branch penalty for taken branches

---

## Timing & Critical Path

### Path 1: ALU Operation (Fastest)
```
Reg Read (Comb) → Forward Mux → ALU → Output
Delay: ~12 ns
Stages: ID (read) → EX (compute)
```

### Path 2: Memory Access (Moderate)
```
Address from ALU → Memory Read → WB Mux
Delay: ~15 ns
Stages: EX (addr) → MEM (read) → WB (select)
```

### Path 3: Branch Logic (longest)
```
Reg Read → Comparator → PC Update
Delay: ~14 ns
Stages: ID (read+compare) → IF (PC update)
```

**50 MHz Constraint**: Period = 20 ns
- All critical paths fit within 20 ns
- Synthesis optimizes for timing

---

## Testing Methodology

### Unit Tests
```
1. ALU: Test all 10 operations with edge cases
2. Register File: Test read/write, x0 hardwire
3. Control Unit: Test all instruction types
```

### Integration Tests
```
1. Single instruction execution
2. Pipeline progression (5-instruction sequence)
3. Data forwarding validation
4. Stall detection and response
5. Branch taken/not taken
```

### Stress Tests
```
1. 1000-cycle simulation
2. Random instruction sequences
3. Back-to-back hazards
4. Maximum branch frequency
```

---

## Performance Estimation

### Ideal Case (No Hazards)
```
IPC = 1.0
CPI = 1.0
Throughput = 50 MHz × 1.0 = 50 MIPS
```

### Real-World (Typical Code)
```
Load-use hazards:   ~5% occurrence = 0.5 cycles penalty per occurrence
Branch penalties:   ~20% branches = 2 cycles × 0.20 = 0.4 cycles
Other stalls:       ~2% = 0.02 cycles

Average CPI = 1.0 + 0.5×0.05 + 0.4 + 0.02 ≈ 1.09
IPC = 1/1.09 ≈ 0.92
Throughput = 50 MHz × 0.92 ≈ 46 MIPS
```

---

## Debugging Tips

### 1. Simulation Doesn't Work
- Check Verilog syntax: `vlog -w` for warnings
- Verify module names match (case-sensitive)
- Ensure proper parameter passing

### 2. Wrong Results
- Check ALU control signals: use `$monitor` or waveforms
- Verify register write-back timing
- Validate instruction encoding

### 3. Synthesis Failures
- Timing: Add pipeline stage or optimize critical path
- Routing: Increase area budget
- Memory: Use block RAMs instead of inferred logic

### 4. FPGA Programming Issues
- Check USB-Blaster connection: `quartus_pgm --list`
- Verify Cyclone IV device detected
- Ensure .sof file generated correctly

---

## Next Steps for Enhancement

### Short-term (Weeks)
- [ ] Add L1 instruction cache (16 entries)
- [ ] Implement branch delay slot
- [ ] Add performance counters

### Medium-term (Months)
- [ ] Multiply/Divide unit (RV32M)
- [ ] Branch Target Buffer (BTB)
- [ ] Better forwarding paths

### Long-term (Quarters)
- [ ] Dual-issue superscalar
- [ ] Out-of-order execution
- [ ] Cache coherency (for multi-core)

---

**Document Version**: 2.0
**Status**: Complete
**Last Updated**: 2026
