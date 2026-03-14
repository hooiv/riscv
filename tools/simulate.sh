#!/usr/bin/env bash
# Simulation automation script for RISC-V processor using ModelSim

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
WORK_DIR="sim_work"
SIM_TIME="2000ns"
VERILOG_FILES="rtl/*.v"
TEST_FILES="sim/*.v"

echo -e "${BLUE}=====================================${NC}"
echo -e "${BLUE}RISC-V Processor Simulation Script${NC}"
echo -e "${BLUE}=====================================${NC}"
echo ""

# Function: Print status
print_status() {
    echo -e "${YELLOW}[*]${NC} $1"
}

# Function: Print success
print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

# Function: Print error
print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

# Check if ModelSim is available
check_modelsim() {
    print_status "Checking for ModelSim installation..."
    
    if command -v vlog &> /dev/null; then
        VLOG_VERSION=$(vlog -version 2>/dev/null | head -1)
        print_success "ModelSim found: $VLOG_VERSION"
        return 0
    else
        print_error "ModelSim not found in PATH"
        print_status "Install ModelSim and add to PATH, or set MODELSIM environment variable"
        return 1
    fi
}

# Create work directory
create_work_dir() {
    print_status "Creating work directory: $WORK_DIR"
    
    if [ -d "$WORK_DIR" ]; then
        print_status "Cleaning existing work directory..."
        rm -rf "$WORK_DIR"
    fi
    
    mkdir -p "$WORK_DIR"
    print_success "Work directory created"
}

# Compile Verilog files
compile_verilog() {
    print_status "Compiling Verilog files..."
    
    # Compile RTL
    print_status "  Compiling RTL modules..."
    vlog -work "$WORK_DIR" $VERILOG_FILES 2>&1 | tee "$WORK_DIR/compile.log"
    
    if [ ${PIPESTATUS[0]} -eq 0 ]; then
        print_success "RTL compilation successful"
    else
        print_error "RTL compilation failed (see $WORK_DIR/compile.log)"
        return 1
    fi
    
    # Compile testbenches
    print_status "  Compiling testbenches..."
    vlog -work "$WORK_DIR" $TEST_FILES 2>&1 | tee -a "$WORK_DIR/compile.log"
    
    if [ ${PIPESTATUS[0]} -eq 0 ]; then
        print_success "Testbench compilation successful"
    else
        print_error "Testbench compilation failed"
        return 1
    fi
}

# Run simulation
run_simulation() {
    local testbench=$1
    
    print_status "Running simulation: $testbench"
    print_status "Simulation time: $SIM_TIME"
    
    # Create do file for automation
    cat > "$WORK_DIR/run.do" << EOF
logarithm *
onerror {resume}
run $SIM_TIME
quit -f
EOF
    
    # Run vsim
    vsim -work "$WORK_DIR" "$testbench" -do "run $SIM_TIME" -batch 2>&1 | \
        tee "$WORK_DIR/simulation.log"
    
    if [ ${PIPESTATUS[0]} -eq 0 ]; then
        print_success "Simulation completed"
        return 0
    else
        print_error "Simulation failed (see $WORK_DIR/simulation.log)"
        return 1
    fi
}

# Run interactive simulation
run_interactive() {
    local testbench=$1
    
    print_status "Starting interactive simulation: $testbench"
    print_status "Common commands:"
    print_status "  run <time>  - Run simulation for specified time (e.g., run 1000ns)"
    print_status "  step        - Step through one instruction"
    print_status "  examine *   - Display all signals"
    print_status "  add wave *  - Add all signals to waveform"
    print_status "  quit        - Exit simulator"
    echo ""
    
    vsim -work "$WORK_DIR" "$testbench" -gui
}

# Generate waveform report
generate_waveform() {
    print_status "Generating waveform dump (VCD format)..."
    
    cat > "$WORK_DIR/wave.do" << 'EOF'
onerror {resume}
log *
run 2000ns
vcd file transcript.vcd
vcd add *
run 1ns
quit -f
EOF
    
    vsim -work "$WORK_DIR" ProcessorTestbench -do "$WORK_DIR/wave.do" -batch
    
    if [ -f "$WORK_DIR/transcript.vcd" ]; then
        print_success "Waveform generated: $WORK_DIR/transcript.vcd"
    fi
}

# Show results
show_results() {
    print_status "Simulation Results:"
    echo ""
    
    if [ -f "$WORK_DIR/simulation.log" ]; then
        print_status "=== Test Output ==="
        grep -E "^=|^---|\[|Initial|Instruction|Stall|Flush" "$WORK_DIR/simulation.log" || \
            print_status "No specific test markers found"
        echo ""
    fi
    
    if [ -f "$WORK_DIR/compile.log" ]; then
        ERRORS=$(grep -ic "error" "$WORK_DIR/compile.log" || true)
        WARNINGS=$(grep -ic "warning" "$WORK_DIR/compile.log" || true)
        
        print_status "Compilation Summary:"
        echo "  Errors:   $ERRORS"
        echo "  Warnings: $WARNINGS"
    fi
}

# Main script logic
main() {
    case "${1:-all}" in
        clean)
            print_status "Cleaning simulation artifacts..."
            rm -rf "$WORK_DIR" *.wdb *.log
            print_success "Cleaned"
            ;;
        
        compile)
            check_modelsim || exit 1
            create_work_dir
            compile_verilog || exit 1
            print_success "Compilation complete"
            ;;
        
        sim)
            check_modelsim || exit 1
            create_work_dir
            compile_verilog || exit 1
            run_simulation "ProcessorTestbench" || exit 1
            show_results
            ;;
        
        alu-test)
            check_modelsim || exit 1
            create_work_dir
            compile_verilog || exit 1
            run_simulation "ALUTestbench" || exit 1
            show_results
            ;;
        
        interactive)
            check_modelsim || exit 1
            create_work_dir
            compile_verilog || exit 1
            run_interactive "ProcessorTestbench"
            ;;
        
        wave)
            check_modelsim || exit 1
            create_work_dir
            compile_verilog || exit 1
            generate_waveform
            ;;
        
        all)
            check_modelsim || exit 1
            create_work_dir
            compile_verilog || exit 1
            run_simulation "ProcessorTestbench" || exit 1
            show_results
            ;;
        
        *)
            echo "Usage: $0 {clean|compile|sim|alu-test|interactive|wave|all}"
            echo ""
            echo "Commands:"
            echo "  clean       - Remove simulation artifacts"
            echo "  compile     - Compile all Verilog files"
            echo "  sim         - Run processor testbench (batch)"
            echo "  alu-test    - Run ALU unit tests"
            echo "  interactive - Run interactive simulation (GUI)"
            echo "  wave        - Generate waveform dump (VCD)"
            echo "  all         - Compile and run processor testbench"
            echo ""
            exit 1
            ;;
    esac
    
    print_success "Script completed"
}

# Run main function
main "$@"
