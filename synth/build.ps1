# Quartus II Build Script for Windows PowerShell
# Usage: .\build.ps1 -Action synthesis|simulation|program|all|clean

param(
    [string]$Action = "all",
    [string]$QuartusPath = "C:\Altera\Quartus",
    [string]$ModelsimPath = "C:\intelFPGA\modelsim_ase"
)

# Colors for console output
function Write-Status {
    param([string]$Message)
    Write-Host "[*] $Message" -ForegroundColor Yellow
}

function Write-Success {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Error-Custom {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

$ProjectName = "risc_processor"

Write-Host "============================================" -ForegroundColor Green
Write-Host "32-bit RISC-V Processor Build Script" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""

# Function to run synthesis
function Invoke-Synthesis {
    Write-Status "Running Quartus II synthesis..."
    
    $QuartusExe = Join-Path $QuartusPath "bin\quartus_map.exe"
    
    if (Test-Path $QuartusExe) {
        $QuartusExe = Join-Path $QuartusPath "bin\quartus.exe"
        & $QuartusExe -c $ProjectName
        Write-Success "Synthesis completed"
    } else {
        Write-Error-Custom "Quartus executable not found at $QuartusExe"
        Write-Host "Please install Altera Quartus II or update QuartusPath parameter"
        return $false
    }
    return $true
}

# Function to run simulation
function Invoke-Simulation {
    Write-Status "Running ModelSim simulation..."
    
    $VlogExe = Join-Path $ModelsimPath "win32aloem\vlog.exe"
    $VsimExe = Join-Path $ModelsimPath "win32aloem\vsim.exe"
    
    if ((Test-Path $VlogExe) -and (Test-Path $VsimExe)) {
        # Create simulation work directory
        if (!(Test-Path "sim_work")) {
            New-Item -ItemType Directory -Path "sim_work" | Out-Null
        }
        
        Write-Status "Compiling Verilog files..."
        & $VlogExe -work sim_work ..\rtl\*.v ..\sim\processor_tb.v
        
        Write-Status "Running simulation..."
        & $VsimExe -work sim_work ProcessorTestbench -do "run 2000ns; quit"
        
        Write-Success "Simulation completed"
    } else {
        Write-Error-Custom "ModelSim executable not found"
        Write-Host "Please install ModelSim or update ModelsimPath parameter"
        return $false
    }
    return $true
}

# Function to generate programming file
function Invoke-GenerateProgrammingFile {
    Write-Status "Generating programming file (.sof)..."
    
    $QuartusAsmExe = Join-Path $QuartusPath "bin\quartus_asm.exe"
    
    if (Test-Path $QuartusAsmExe) {
        & $QuartusAsmExe -c $ProjectName
        
        if (Test-Path "output_files\$ProjectName.sof") {
            Write-Success "Programming file generated: output_files\$ProjectName.sof"
        } else {
            Write-Error-Custom "Failed to generate programming file"
            return $false
        }
    } else {
        Write-Error-Custom "Quartus Assembler not found"
        return $false
    }
    return $true
}

# Function to program FPGA
function Invoke-ProgramFPGA {
    Write-Status "Programming FPGA board..."
    
    $QuartusPgmExe = Join-Path $QuartusPath "bin\quartus_pgm.exe"
    
    if (Test-Path $QuartusPgmExe) {
        Write-Host "Make sure USB-Blaster cable is connected to board..." -ForegroundColor Cyan
        
        # List available devices
        Write-Status "Detecting JTAG devices..."
        & $QuartusPgmExe --list
        
        Write-Status "Programming device..."
        & $QuartusPgmExe -c "USB-Blaster" -m JTAG -o "P;output_files\$ProjectName.sof"
        
        Write-Success "FPGA programmed successfully"
    } else {
        Write-Error-Custom "Quartus Programmer not found"
        return $false
    }
    return $true
}

# Function to clean build artifacts
function Invoke-Clean {
    Write-Status "Cleaning build artifacts..."
    
    $DirsToDelete = @("db", "incremental_db", "output_files", "sim_work")
    
    foreach ($Dir in $DirsToDelete) {
        if (Test-Path $Dir) {
            Remove-Item -Path $Dir -Recurse -Force
            Write-Success "Removed: $Dir"
        }
    }
    
    # Remove report files
    Get-Item -Path "*.rpt", "*.summary", "*.smsg" -ErrorAction SilentlyContinue | 
        Remove-Item -Force
    
    Write-Success "Cleanup completed"
}

# Main execution
$Success = $true

switch ($Action.ToLower()) {
    "synthesis" {
        $Success = Invoke-Synthesis
    }
    "simulation" {
        $Success = Invoke-Simulation
    }
    "program" {
        $Success = (Invoke-GenerateProgrammingFile) -and (Invoke-ProgramFPGA)
    }
    "all" {
        $Success = (Invoke-Synthesis) -and (Invoke-Simulation) -and (Invoke-GenerateProgrammingFile)
    }
    "clean" {
        Invoke-Clean
    }
    default {
        Write-Host "Usage: .\build.ps1 -Action <action>" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Actions:" -ForegroundColor Cyan
        Write-Host "  synthesis  - Run Quartus synthesis and place & route"
        Write-Host "  simulation - Run ModelSim testbench simulation"
        Write-Host "  program    - Generate and program FPGA via USB-Blaster"
        Write-Host "  all        - Run synthesis, simulation, and generate file (no programming)"
        Write-Host "  clean      - Remove all build artifacts"
        Write-Host ""
        Write-Host "Parameters:" -ForegroundColor Cyan
        Write-Host "  -QuartusPath   Path to Quartus installation (default: C:\Altera\Quartus)"
        Write-Host "  -ModelsimPath  Path to ModelSim installation (default: C:\intelFPGA\modelsim_ase)"
        Write-Host ""
        exit 1
    }
}

if ($Success) {
    Write-Success "Build completed successfully"
} else {
    Write-Error-Custom "Build failed. Check error messages above."
    exit 1
}
