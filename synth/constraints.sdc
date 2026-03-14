# Altera Cyclone IV Synthesis Constraints
# For 32-bit RISC-V 5-Stage Pipelined Processor

# =============================================================================
# TIMING CONSTRAINTS
# =============================================================================

# Clock constraint: 50 MHz
create_clock -name {clk} -period 20 [get_ports {clk}]

# Set clock uncertainty
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold 0.2 [get_clocks clk]

# =============================================================================
# I/O CONSTRAINTS
# =============================================================================

# Reset signal (active-low)
set_false_path -from [get_ports {rst_n}]
set_false_path -to [get_ports {*}] -from [get_ports {rst_n}]

# =============================================================================
# OPTIMIZATION DIRECTIVES
# =============================================================================

# Settings for Altera Quartus II
set_option -enable_optimal_retiming true
set_option -enforce_single_cascade_limit false

# =============================================================================
# AREA AND POWER CONSTRAINTS
# =============================================================================

# Estimated resource usage: ~3000-4000 LUTs on Cyclone IV
# Estimated memory usage: ~8 MB for memories
# Maximum power: ~100 mW at 50 MHz with 1.2V supply

# =============================================================================
# HDL SYNTHESIS OPTIONS
# =============================================================================

# Use synchronous design practices
set_option -include_verilog_lpm true

# Optimization effort
set_option -optimization_technique area
set_option -allow_logic_optimization true

# =============================================================================
# PLACEMENT AND ROUTING
# =============================================================================

# Spread logic across FPGA
set_option -auto_place true
set_option -auto_route true

# =============================================================================
# MEMORY OPTIONS
# =============================================================================

# Infer hardware memory blocks for registers
set_option -ram_init_method "all_outputs_valid"
