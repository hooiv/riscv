# RISC-V RV32I Instruction Set Architecture (ISA) Quick Reference

## Instruction Formats

```
R-Type (Register-Register):
[funct7(7)] [rs2(5)] [rs1(5)] [funct3(3)] [rd(5)] [opcode(7)]
Bits:  31-25        24-20     19-15      14-12     11-7     6-0

I-Type (Immediate):
[imm(12)] [rs1(5)] [funct3(3)] [rd(5)] [opcode(7)]
Bits: 31-20      19-15      14-12     11-7    6-0

S-Type (Store):
[imm[11:5](7)] [rs2(5)] [rs1(5)] [funct3(3)] [imm[4:0](5)] [opcode(7)]
Bits:  31-25          24-20     19-15      14-12       11-7        6-0

B-Type (Branch):
[imm[12|10:5](7)] [rs2(5)] [rs1(5)] [funct3(3)] [imm[4:1|11](5)] [opcode(7)]
Bits: 31-25/30-25       24-20     19-15      14-12       11-8/7          6-0

J-Type (Jump):
[imm[20|10:1|11|19:12](20)] [rd(5)] [opcode(7)]
Bits: 31-12                 11-7    6-0
```

## Arithmetic Instructions (R-Type)

| Instruction | Encoding | Operation | Flags |
|------------|----------|-----------|-------|
| ADD rd, rs1, rs2 | funct7=0x00 | rd = rs1 + rs2 | - |
| SUB rd, rs1, rs2 | funct7=0x20 | rd = rs1 - rs2 | - |
| SLL rd, rs1, rs2 | funct3=0x1 | rd = rs1 << (rs2[4:0]) | - |
| SLT rd, rs1, rs2 | funct3=0x2 | rd = (rs1 <s rs2) ? 1 : 0 | LT_flag |
| SLTU rd, rs1, rs2 | funct3=0x3 | rd = (rs1 <u rs2) ? 1 : 0 | LT_flag |
| XOR rd, rs1, rs2 | funct3=0x4 | rd = rs1 ^ rs2 | - |
| SRL rd, rs1, rs2 | funct3=0x5, f7=0x00 | rd = rs1 >> (rs2[4:0]) | - |
| SRA rd, rs1, rs2 | funct3=0x5, f7=0x20 | rd = rs1 >>> (rs2[4:0]) | - |
| OR rd, rs1, rs2 | funct3=0x6 | rd = rs1 \| rs2 | - |
| AND rd, rs1, rs2 | funct3=0x7 | rd = rs1 & rs2 | - |

## Immediate Instructions (I-Type)

| Instruction | Operation | Notes |
|------------|-----------|-------|
| ADDI rd, rs1, imm | rd = rs1 + sign_ext(imm[11:0]) | imm is 12-bit signed |
| SLTI rd, rs1, imm | rd = (rs1 <s imm) ? 1 : 0 | 12-bit signed comparison |
| SLTIU rd, rs1, imm | rd = (rs1 <u imm) ? 1 : 0 | 12-bit unsigned comparison |
| XORI rd, rs1, imm | rd = rs1 ^ sign_ext(imm) | Immediate XOR |
| ORI rd, rs1, imm | rd = rs1 \| sign_ext(imm) | Immediate OR |
| ANDI rd, rs1, imm | rd = rs1 & sign_ext(imm) | Immediate AND |
| SLLI rd, rs1, imm | rd = rs1 << imm[4:0] | Shift by immediate |
| SRLI rd, rs1, imm | rd = rs1 >> imm[4:0] | Logical shift right |
| SRAI rd, rs1, imm | rd = rs1 >>> imm[4:0] | Arithmetic shift right |

## Load Instructions (I-Type)

| Instruction | Size | Sign Extension | Notes |
|------------|------|-----------------|-------|
| LW rd, offset(rs1) | 32-bit | N/A | Load word (full 32-bit) |
| LH rd, offset(rs1) | 16-bit | Sign-extended | Load halfword |
| LHU rd, offset(rs1) | 16-bit | Zero-extended | Load halfword unsigned |
| LB rd, offset(rs1) | 8-bit | Sign-extended | Load byte |
| LBU rd, offset(rs1) | 8-bit | Zero-extended | Load byte unsigned |

Memory address = rs1 + sign_extend(imm[11:0])

## Store Instructions (S-Type)

| Instruction | Size | Notes |
|------------|------|-------|
| SW rs2, offset(rs1) | 32-bit | Store word |
| SH rs2, offset(rs1) | 16-bit | Store halfword |
| SB rs2, offset(rs1) | 8-bit | Store byte |

Memory address = rs1 + sign_extend(imm[11:0])

## Branch Instructions (B-Type)

| Instruction | Condition | Encoding |
|------------|-----------|----------|
| BEQ rs1, rs2, offset | rs1 == rs2 | funct3=0x0 |
| BNE rs1, rs2, offset | rs1 != rs2 | funct3=0x1 |
| BLT rs1, rs2, offset | rs1 <s rs2 | funct3=0x4 |
| BGE rs1, rs2, offset | rs1 >=s rs2 | funct3=0x5 |
| BLTU rs1, rs2, offset | rs1 <u rs2 | funct3=0x6 |
| BGEU rs1, rs2, offset | rs1 >=u rs2 | funct3=0x7 |

Branch address = PC + sign_extend(imm[12:1]) << 1

## Jump Instructions (J-Type & I-Type)

| Instruction | Format | Operation |
|------------|--------|-----------|
| JAL rd, offset | J-Type | rd = PC+4; PC = PC + imm |
| JALR rd, offset(rs1) | I-Type | rd = PC+4; PC = rs1 + imm |

JAL address offset: sign_extend(imm[20:1]) << 1 (20-bit signed)
JALR address offset: sign_extend(imm[11:0]) (12-bit signed)

## Register Conventions

| Register | ABI Name | Use | Preserved on Call |
|----------|----------|-----|-------------------|
| x0 | zero | Always 0 | N/A |
| x1 | ra | Return address | No |
| x2 | sp | Stack pointer | Yes |
| x3 | gp | Global pointer | Yes |
| x4 | tp | Thread pointer | Yes |
| x5-x7 | t0-t2 | Temporaries | No |
| x8 | s0/fp | Saved / Frame pointer | Yes |
| x9 | s1 | Saved | Yes |
| x10-x11 | a0-a1 | Return values | No |
| x12-x17 | a2-a7 | Function arguments | No |
| x18-x27 | s2-s11 | Saved | Yes |
| x28-x31 | t3-t6 | Temporaries | No |

## Encoding Examples

### Example 1: ADD x1, x2, x3
```
Opcode:   0110011 (7'b0110011)
rd:       x1 = 00001 (5'b00001)
funct3:   000 (R-type)
rs1:      x2 = 00010 (5'b00010)
rs2:      x3 = 00011 (5'b00011)
funct7:   0000000 (ADD)

Binary: [0000000][00011][00010][000][00001][0110011]
Hex:    0x00310033
```

### Example 2: ADDI x4, x3, 255
```
Opcode:   0010011 (7'b0010011)
rd:       x4 = 00100 (5'b00100)
funct3:   000 (ADDI)
rs1:      x3 = 00011 (5'b00011)
imm:      255 = 0x0FF (12-bit)

Binary: [000000001111][00011][000][00100][0010011]
Hex:    0x0FF18213
```

### Example 3: BEQ x1, x2, +8
```
Opcode:   1100011 (7'b1100011)
funct3:   000 (BEQ)
rs1:      x1 = 00001
rs2:      x2 = 00010
imm[12]:  0, imm[10:5]=000001, imm[4:1]=0000, imm[11]=0

Binary: [0000000][00010][00001][000][00000][1100011]
Hex:    0x00208463
```

## Instruction Execution Timeline

### 5-Cycle Execution (No Hazards)
```
Cycle    IF              ID              EX              MEM             WB
1        Fetch instr     -               -               -               -
2        Fetch next      Decode          -               -               -
3        Fetch next+1    Decode          Execute         -               -
4        Fetch next+2    Decode          Execute         Memory          -
5        Fetch next+3    Decode          Execute         Memory          Write-back
         (Instruction completes after cycle 5)
```

### With Data Forwarding
```
ADD x1, x2, x3      (cycles 1-5)
ADD x4, x1, x5      (cycles 2-6 with forwarding from cycle 4)
Result: x1 available via forwarding, no stall!
```

### With Load-Use Hazard
```
LW x1, 0(sp)        (cycles 1-5)
ADD x4, x1, x5      (stalled at cycle 2-3)
                    (cycles 3-7 after stall)
Result: 1-cycle stall required
```

## Memory Layout (32-bit addresses)

```
0x00000000 - 0x00000FFF : Instruction Memory (4 KB)
0x00001000 - 0x00001FFF : Data Memory (4 KB)
0x00002000+             : Available for expansion
```

## Calling Convention Summary

### Function Call
```assembly
JAL ra, function        # Jump and save return address in x1
```

### Function Prologue
```assembly
ADDI sp, sp, -16        # Allocate stack space
SW x8, 12(sp)           # Save frame pointer
SW ra, 8(sp)            # Save return address
ADDI x8, sp, 16         # Setup new frame pointer
```

### Function Epilogue
```assembly
LW x8, 12(sp)           # Restore frame pointer
LW ra, 8(sp)            # Restore return address
ADDI sp, sp, 16         # Deallocate stack space
JALR x0, 0(ra)          # Return (x0 = jump target discarded)
```

## Assembly Language Examples

### Example 1: Fibonacci
```assembly
ADDI x1, x0, 0          # a = 0 (x1)
ADDI x2, x0, 1          # b = 1 (x2)
ADDI x3, x0, 10         # count = 10 (x3)
ADDI x4, x0, 0          # temp (x4)

loop:
ADD x4, x1, x2          # temp = a + b
ADD x1, x0, x2          # a = b
ADD x2, x0, x4          # b = temp
ADDI x3, x3, -1         # count--
BNE x3, x0, loop        # if (count != 0) goto loop
```

### Example 2: Array Sum
```assembly
ADDI x5, x0, 0          # sum = 0 (x5)
ADDI x3, x0, 0          # i = 0 (x3)
ADDI x4, x0, 10         # n = 10 (x4)

loop:
SLL x6, x3, 2           # index = i * 4 (word offset)
ADD x6, x2, x6          # address = array + index
LW x7, 0(x6)            # load array[i]
ADD x5, x5, x7          # sum += array[i]
ADDI x3, x3, 1          # i++
BLT x3, x4, loop        # if (i < n) goto loop
```

## Performance Metrics

| Metric | Value |
|--------|-------|
| Clock Frequency | 50 MHz |
| Period | 20 ns |
| Ideal CPI | 1.0 |
| Realistic CPI | 1.09 |
| Instruction Throughput | 46 MIPS (average) |
| Pipeline Depth | 5 stages |
| Register Set | 32 x 32-bit |

---

**Version**: 1.0
**Status**: Complete
**Last Updated**: 2026
