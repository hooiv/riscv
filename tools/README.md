# Tools and Scripts

This directory contains helper scripts for development, simulation, and testing of the RISC-V processor.

## Available Scripts

### simulate.sh
**Purpose**: Automated ModelSim simulation and testbench execution

**Platform**: Linux/macOS/WSL

**Usage**:
```bash
./simulate.sh [command]
```

**Commands**:
- `clean` - Remove simulation artifacts
- `compile` - Compile all Verilog files
- `sim` - Run processor testbench (batch mode)
- `alu-test` - Run ALU unit tests
- `interactive` - Run interactive simulation with GUI
- `wave` - Generate waveform dump (VCD format)
- `all` - Full compile and simulate (default)

**Examples**:
```bash
# Full simulation
./simulate.sh all

# Clean and recompile
./simulate.sh clean && ./simulate.sh compile

# Run ALU tests
./simulate.sh alu-test

# Interactive debugging
./simulate.sh interactive
```

### generate_vectors.py
**Purpose**: Generate test vectors for assembly program testing

**Platform**: Python 3.6+

**Usage**:
```bash
python generate_vectors.py --program <asm_file> --output <v_file>
```

## Directory Structure

```
tools/
├── simulate.sh          # Simulation automation script
├── generate_vectors.py  # Test vector generator (if available)
└── README.md           # This file
```

## Environment Variables

### ModelSim Location
If ModelSim is not in your PATH, set:
```bash
export PATH="/path/to/modelsim/bin:$PATH"
```

### Windose (PowerShell)
```powershell
$env:Path += ";C:\intelFPGA\modelsim_ase\win32aloem"
```

## Common Workflows

### Workflow 1: Quick Simulation
```bash
cd tools
./simulate.sh all
```

### Workflow 2: Debug with Waveforms
```bash
cd tools
./simulate.sh wave
# View with: gtkwave ../sim_work/transcript.vcd
```

### Workflow 3: Interactive Development
```bash
cd tools
./simulate.sh interactive
# In ModelSim window:
# vsim> run 100ns
# vsim> examine /ProcessorTestbench/dut/*
```

### Workflow 4: ALU Development
```bash
cd tools
./simulate.sh alu-test
```

## Performance Monitoring

### Measure Simulation Speed
```bash
time ./simulate.sh sim
```

### Typical Performance (ModelSim)
- Compilation: 5-10 seconds
- Simulation (2000ns): 3-5 seconds
- Total: 10-15 seconds

## Troubleshooting

### Problem: "vlog: command not found"
**Solution**: Install ModelSim or add to PATH
```bash
# Linux/macOS
export PATH="/path/to/modelsim/bin:$PATH"

# Windows (PowerShell)
$env:Path += ";C:\intelFPGA\modelsim_ase\win32aloem"
```

### Problem: "work directory mismatch"
**Solution**: Clean and recompile
```bash
./simulate.sh clean
./simulate.sh compile
```

### Problem: "Undefined variable" in simulation
**Solution**: Check Verilog file list in test
- Ensure all RTL files are compiled before testbenches
- Order matters: ALU → Register File → Control Unit → Processor

### Problem: Simulation runs but no output
**Solution**: Enable logging in do file
```bash
# In simulate.sh, add this to run.do:
transcript on
log *
```

## Advanced Usage

### Custom Simulation Time
Edit `simulate.sh` to change:
```bash
SIM_TIME="5000ns"  # Change to desired time
```

### Run Specific Testbench
```bash
vsim -work sim_work ALUTestbench
```

### View Generated Logs
```bash
cat sim_work/compile.log    # Compilation errors/warnings
cat sim_work/simulation.log # Simulation output
```

## Integration with IDEs

### VS Code
Create `.vscode/tasks.json`:
```json
{
    "tasks": [
        {
            "label": "Simulate RISC-V",
            "type": "shell",
            "command": "bash",
            "args": ["tools/simulate.sh", "all"],
            "group": {"kind": "build", "isDefault": true}
        }
    ]
}
```

Then run: `Ctrl+Shift+B`

### Sublime Text
Add to `~/.config/sublime-text-3/Packages/User/Verilog.sublime-build`:
```json
{
    "cmd": ["bash", "tools/simulate.sh", "all"],
    "working_dir": "${project_path}"
}
```

## Continuous Integration

### GitHub Actions Example
```yaml
name: Simulation
on: [push]
jobs:
  simulate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Install ModelSim
        run: # ModelSim installation steps
      - name: Run Tests
        run: cd tools && ./simulate.sh all
```

## Performance Optimization Tips

1. **Reduce simulation time** for quick tests
   ```bash
   export SIM_TIME="500ns"  # Quick test
   ```

2. **Use batch mode** instead of GUI for speed
   ```bash
   vsim -batch -do "run 2000ns"
   ```

3. **Disable waveform recording** for faster simulation
   ```bash
   # Comment out 'log *' in do file
   ```

4. **Compile to library** to cache results
   ```bash
   vlib work
   vmap work work
   ```

## Creating New Testbenches

1. Create new file in `sim/` directory
2. Add to test list in `simulate.sh`
3. Run: `./simulate.sh <testname>`

**Template**:
```verilog
`timescale 1ns / 1ps

module TestName;
    // Signals
    reg clk, rst_n;
    
    // DUT instantiation
    MyModule dut (
        .clk(clk),
        .rst_n(rst_n)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end
    
    // Test
    initial begin
        rst_n = 0;
        #20 rst_n = 1;
        
        // Your test code
        
        $finish;
    end
endmodule
```

## Version History

- **1.0** (2026): Initial release
- Supports ModelSim (all versions)
- Compatible with Verilog 2005 and SystemVerilog

---

**Status**: Production Ready
**Last Updated**: 2026
