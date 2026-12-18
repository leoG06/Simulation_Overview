# ==============================================================================
# Sentaurus Device (sdevice --tcl) — Example: Simple Transistor Id-Vds Sweeps
# ==============================================================================
# Derived From : ../Template/Sdevice/template_des.cmd
# Sweeps       : Drain Current (Id) vs. Drain-Source Voltage (Vds: 0 -> 3 V)
#                at fixed Gate Voltage: Vgs = -2 V.
#
# HOW TO RUN:
#   cd Sdevice
#   sdevice --tcl simple_transistor_des.cmd
#
# OUTPUTS (in ../Results/):
#   - IdVd_Vgm2_simple_transistor_des.plt (Vgs = -2 V)
# ==============================================================================

foreach {tag vgs} {
    Vgm2 -2.0
} {
    if {$vgs == 0.0} {
        set gate_setup_block ""
    } else {
        set gate_setup_block "
    # Unplotted Gate Pre-Bias: Ramp Gate from 0.0 V to $vgs V while Vds = 0.0 V
    NewCurrentPrefix = \"../Results/bias_${tag}_\"
    Quasistationary(
        InitialStep = 0.02 Increment = 1.3 Decrement = 2.0
        MaxStep     = 0.05 MinStep   = 1e-6
        Goal { Name = \"gate\" Voltage = $vgs }
    ) { Coupled { Poisson Electron Hole } }
"
    }

    sdevice "
# ------------------------------------------------------------------------------
# 1. FILE SECTION: Input Mesh (from Sprocess) and Output Paths (for Svisual)
# ------------------------------------------------------------------------------
File {
    Grid    = \"../Results/simple_transistor_fps.tdr\"
    Plot    = \"../Results/simple_transistor_${tag}_des.tdr\"
    Current = \"simple_transistor_des.plt\"
    Output  = \"../Results/simple_transistor_${tag}_des.log\"
}

# ------------------------------------------------------------------------------
# 2. ELECTRODE SECTION: Terminal Definitions (Must Match `contact name=...`)
# ------------------------------------------------------------------------------
Electrode {
    { Name = \"source\"    Voltage = 0.0 }
    { Name = \"gate\"      Voltage = 0.0 }
    { Name = \"drain\"     Voltage = 0.0 }
    { Name = \"substrate\" Voltage = 0.0 }
}

# ------------------------------------------------------------------------------
# 3. PHYSICS SECTION: Semiconductor Transport & Recombination Models
# ------------------------------------------------------------------------------
Physics {
    Fermi
    EffectiveIntrinsicDensity( OldSlotboom )
    Mobility(
        DopingDep
        HighFieldSaturation( GradQuasiFermi )
        Enormal( Lombardi )
    )
    Recombination(
        SRH( DopingDep )
    )
}

# ------------------------------------------------------------------------------
# 4. PLOT SECTION: 2D Spatial Fields Saved to Output .tdr
# ------------------------------------------------------------------------------
Plot {
    Doping DonorConcentration AcceptorConcentration
    ElectrostaticPotential ElectricField/Vector
    eDensity hDensity
    TotalCurrent/Vector eCurrent/Vector hCurrent/Vector
    ConductionBandEnergy ValenceBandEnergy
    eQuasiFermi hQuasiFermi
}

# ------------------------------------------------------------------------------
# 5. MATH SECTION: Linear Solver & Newton-Raphson Convergence Settings
# ------------------------------------------------------------------------------
Math {
    Method            = Pardiso
    Number_of_Threads = 8
    Digits            = 4
    Iterations        = 20
    Notdamped         = 8
    LineSearchDamping = 1e-4
    RHSmin            = 1e-15
    RelErrControl
    ErrRef(electron)  = 1e12
    ErrRef(hole)      = 1e12
    Derivatives
}

# ------------------------------------------------------------------------------
# 6. SOLVE SECTION: 0 V Equilibrium -> Gate Bias ($vgs V) -> Sweep Vds (0 -> 3 V)
# ------------------------------------------------------------------------------
Solve {
    NewCurrentPrefix = \"../Results/init_${tag}_\"
    Coupled(Iterations = 100) { Poisson }
    Coupled(Iterations = 50)  { Poisson Electron Hole }
$gate_setup_block
    NewCurrentPrefix = \"../Results/IdVd_${tag}_\"
    Quasistationary(
        InitialStep = 0.02 Increment = 1.4 Decrement = 2.0
        MaxStep     = 0.15 MinStep   = 1e-6
        Goal { Name = \"drain\" Voltage = 3.0 }
    ) { Coupled { Poisson Electron Hole } }
}
"
}
