#!/usr/bin/env bash
# Quartus II Synthesis and Build Script for RISC-V Processor
# Usage: ./build.sh [synthesis|simulation|all]

set -e

PROJECT_NAME="risc_processor"
QUARTUS_DIR="/c/Program Files/Altera/Quartus/bin"
MODELSIM_DIR="/c/intelFPGA/modelsim_ase/bin"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== RISC-V 5-Stage Processor Build Script ===${NC}"

# Function to print status
print_status() {
    echo -e "${YELLOW}[*]${NC} $1"
}

# Function to print error
print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to print success
print_success() {
    echo -e "${GREEN}[OK]${NC} $1"
}

# Step 1: Create Quartus Project
create_project() {
    print_status "Creating Quartus II project..."
    
    if [ ! -f "$PROJECT_NAME.qpf" ]; then
        # Build using Quartus commands
        print_status "Project file not found. Run Quartus GUI to create project first."
        return 1
    fi
    
    print_success "Project file exists: $PROJECT_NAME.qpf"
}

# Step 2: Synthesis
run_synthesis() {
    print_status "Running synthesis with Quartus..."
    
    if command -v quartus.exe &> /dev/null; then
        # Use Quartus command line
        quartus -c $PROJECT_NAME compile
        print_success "Synthesis completed"
    else
        print_error "Quartus not found in PATH. Please install Altera Quartus II."
        return 1
    fi
}

# Step 3: Simulation
run_simulation() {
    print_status "Running ModelSim simulation..."
    
    if command -v vsim.exe &> /dev/null; then
        # Create simulation directory
        mkdir -p sim_work
        
        # Compile Verilog files
        vlog -work sim_work ../rtl/*.v ../sim/processor_tb.v
        
        # Run simulation
        vsim -work sim_work -gui ProcessorTestbench \
            -do "run 2000ns; quit"
        
        print_success "Simulation completed"
    else
        print_error "ModelSim not found in PATH."
        return 1
    fi
}

# Step 4: Generate Programming File
generate_programming_file() {
    print_status "Generating programming file (.sof)..."
    
    if command -v quartus.exe &> /dev/null; then
        quartus_asm -c $PROJECT_NAME
        print_success "Programming file generated: $PROJECT_NAME.sof"
    else
        print_error "Quartus not found."
        return 1
    fi
}

# Step 5: Program FPGA
program_fpga() {
    print_status "Programming FPGA board..."
    
    if command -v quartus_pgm.exe &> /dev/null; then
        # Make sure USB-Blaster cable is connected
        quartus_pgm --enable
        quartus_pgm -c "USB-Blaster" -m JTAG -o "P;$PROJECT_NAME.sof"
        print_success "FPGA programmed successfully"
    else
        print_error "Quartus Programmer not found."
        return 1
    fi
}

# Main logic
case "${1:-all}" in
    synthesis)
        create_project && run_synthesis
        ;;
    simulation)
        run_simulation
        ;;
    program)
        generate_programming_file && program_fpga
        ;;
    all)
        create_project && run_synthesis && \
        run_simulation && \
        generate_programming_file
        ;;
    clean)
        print_status "Cleaning build artifacts..."
        rm -rf db incremental_db output_files sim_work *.rpt *.summary *.smsg
        print_success "Cleaned"
        ;;
    *)
        echo "Usage: $0 {synthesis|simulation|program|all|clean}"
        echo ""
        echo "Commands:"
        echo "  synthesis  - Run Quartus synthesis"
        echo "  simulation - Run ModelSim testbench"
        echo "  program    - Generate and program FPGA"
        echo "  all        - Run all steps except programming"
        echo "  clean      - Remove build artifacts"
        exit 1
        ;;
esac

print_success "Build script completed"
