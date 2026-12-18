# ==============================================================================
# Sentaurus Process (sprocess) — NRF Tapeout #2 Shared Process Template
# ==============================================================================
# WHAT TO EDIT FOR YOUR DEVICE:
#   1. Copy your GDSII file (.gds) into this Sprocess/ folder.
#   2. SECTION 1: Update `gds_file`, `gds_cell`, `gds_cutline`, and `gds_scale`
#      (the cutline start/end coordinates and total length depend on your GDS
#      file size and where you slice your device).
#   3. SECTION 2: Update the intermediate `line y` mesh coordinates so they stay
#      strictly between `$Ymin` and `$Ymax` and align with your device's edges.
#   4. SECTION 4: Update `contact` names and box coordinates (`ylo`/`yhi`) to
#      match your metal pads along your cutline AND ../Sdevice/template_des.cmd.
#
# HOW TO RUN:
#   cd Sprocess
#   sprocess template_fps.cmd
#
# OUTPUT: ../Results/device_fps.tdr
# (For detailed rationale on TCAD modeling choices, see SOP 02.)
# ==============================================================================

# --- Global Settings ---
pdbSet InfoDefault 1                                   ;# Standard log verbosity
math numThreads= 8                                     ;# Parallel CPU threads
mgoals analytic.thickness= 2.0<um> dx= 0.04 dy= 1.0    ;# Default deposition/etch grid

# ------------------------------------------------------------------------------
# SECTION 1: GDSII Layout Import & Mask Creation  [EDIT FOR YOUR DEVICE]
# ------------------------------------------------------------------------------
set gds_file    "Simple_Transistor_sprocess.gds"       ;# Your GDSII layout file
set gds_cell    "Leo_SimpleTransistor_sprocess"        ;# Top cell name in GDSII
# 2D cutline "x1 y1 x2 y2" in GDS units — MUST be updated for your GDS size & slice location!
set gds_cutline "0.0 50000.0 500000.0 50000.0"
set gds_scale   1e-3                                   ;# GDS DBU to um (1e-3 for 1 nm DBU)

# Load 2D cross-section of GDS layers 1:0..8:0
icwb gds.file= $gds_file \
     cell= $gds_cell \
     layer.numbers= {1:0 2:0 3:0 4:0 5:0 6:0 7:0 8:0} \
     layer.names= {MASK1 MASK2 MASK3 MASK4 MASK5 MASK6 MASK7 MASK8} \
     sim2d= $gds_cutline \
     scale= $gds_scale

# Extract lateral domain bounds from the 2D cutline
set Ymin [icwb bbox left]
set Ymax [icwb bbox right]
LogFile "ICWB 2D Domain: Ymin = $Ymin um, Ymax = $Ymax um"

# Create 2D lithography masks from imported GDS layers
icwb.create.mask name= MASK1 layer.name= MASK1 polarity= negative  ;# Alignment Mark
icwb.create.mask name= MASK2 layer.name= MASK2 polarity= negative  ;# Active Diffusion Window
icwb.create.mask name= MASK3 layer.name= MASK3 polarity= negative  ;# SOG / S-D Pattern
icwb.create.mask name= MASK4 layer.name= MASK4 polarity= negative  ;# Gate Window
icwb.create.mask name= MASK5 layer.name= MASK5 polarity= negative  ;# Contact Vias
icwb.create.mask name= MASK6 layer.name= MASK6 polarity= negative  ;# Metal 1 Pads
icwb.create.mask name= MASK7 layer.name= MASK7 polarity= negative  ;# ILD Vias
icwb.create.mask name= MASK8 layer.name= MASK8 polarity= negative  ;# Metal 2 Pads

# ------------------------------------------------------------------------------
# SECTION 2: Initial 2D Mesh & Substrate  [ADJUST `line y` TO YOUR LAYOUT]
# ------------------------------------------------------------------------------
# Depth (X) mesh: 0 um = Si surface, positive downward into wafer
line x location= 0.0<um>   spacing= 0.04<um> tag= SiTop
line x location= 0.4<um>   spacing= 0.04<um>
line x location= 1.5<um>   spacing= 0.15<um>
line x location= 5.0<um>   spacing= 0.5<um>
line x location= 20.0<um>  spacing= 2.5<um>  tag= SiBottom

# Lateral (Y) mesh: $Ymin..$Ymax are set automatically by your `gds_cutline` length.
# NOTE: Update, add, or remove the intermediate `line y` values below so EVERY value
#       falls strictly inside ($Ymin, $Ymax) and aligns with your cutline's feature edges!
line y location= $Ymin     spacing= 15.0<um> tag= Left
line y location= 160.0<um> spacing= 4.0<um>
line y location= 210.0<um> spacing= 8.0<um>
line y location= 260.0<um> spacing= 0.8<um>
line y location= 295.0<um> spacing= 5.0<um>
line y location= 330.0<um> spacing= 0.8<um>
line y location= 380.0<um> spacing= 8.0<um>
line y location= 430.0<um> spacing= 4.0<um>
line y location= $Ymax     spacing= 15.0<um> tag= Right

# Initialize P-type (100) Silicon wafer (1e15 cm^-3 Boron)
region Silicon xlo= SiTop xhi= SiBottom ylo= Left yhi= Right
init field= Boron \
     concentration= 1.0e15<cm-3> \
     wafer.orient= 100

# ------------------------------------------------------------------------------
# SECTION 3: NRF Tapeout #2 Fabrication Flow  [SHARED PROCESS]
# ------------------------------------------------------------------------------

# [01-03] Alignment Mark: Pattern MASK1, etch 200 nm Si trench, strip resist
photo mask=MASK1 thickness=1.8<um>
etch material=Silicon type=anisotropic thickness=0.2<um>
strip Photoresist

# [04] Field Oxide #1: Wet thermal oxidation (1000 C, 80 min, ~400 nm)
diffuse temperature=1000<C> time=80<min> H2O

# [05-07] Active Window: Pattern MASK2, isotropic 400 nm BOE oxide etch, strip resist
photo mask=MASK2 thickness=1.8<um>
etch material=Oxide type=isotropic thickness=0.4<um>
strip Photoresist

# [08] Spin-On-Glass (SOG): Raise Oxide P-diffusivity, deposit 200 nm P-doped oxide
set default_ox_p_dstar [pdbGet Oxide Phosphorus Dstar]
pdbSet Oxide Phosphorus Dstar 1.0e-12
deposit material=Oxide \
        type=isotropic \
        thickness=0.2<um> \
        species=Phosphorus \
        concentration=1.0e19<cm-3>

# [09] Channel Pre-Deposition Anneal: 850 C, 5 min in N2
diffuse temperature=850<C> time=5<min> N2

# [10-12] SOG Patterning: Pattern MASK3, 600 nm isotropic BOE etch, strip resist
photo mask=MASK3 thickness=1.8<um>
etch material=Oxide type=isotropic thickness=0.6<um>
strip Photoresist

# [13] N+ Source/Drain Drive-In Anneal: 1000 C, 120 min in N2
diffuse temperature=1000<C> time=120<min> N2

# [14] Global Oxide/SOG Strip: 400 nm isotropic BOE etch & restore SiO2 P-diffusivity
etch material=Oxide type=isotropic thickness=0.4<um>
pdbSet Oxide Phosphorus Dstar $default_ox_p_dstar

# [15] Field Oxide #2: Wet thermal oxidation (1000 C, 80 min, ~400 nm)
diffuse temperature=1000<C> time=80<min> H2O

# [16-18] Gate Window: Pattern MASK4, 400 nm isotropic BOE oxide etch, strip resist
photo mask=MASK4 thickness=1.8<um>
etch material=Oxide type=isotropic thickness=0.4<um>
strip Photoresist

# [19] Gate Oxide: Dry thermal oxidation (1000 C, 45 min, ~40 nm)
diffuse temperature=1000<C> time=45<min> O2

# [20-22] Contact Vias: Pattern MASK5, 600 nm isotropic BOE oxide etch, strip resist
photo mask=MASK5 thickness=1.8<um>
etch material=Oxide type=isotropic thickness=0.6<um>
strip Photoresist

# [23-25] Metal 1 (300 nm Al): Refine lateral grid, deposit Al, pattern MASK6, etch Al, strip resist
mgoals analytic.thickness= 2.0<um> dx= 0.04 dy= 0.1
deposit material=Aluminum type=isotropic thickness=0.3<um>
photo mask=MASK6 thickness=1.5<um>
etch material=Aluminum type=anisotropic thickness=1.2<um>
strip Photoresist
mgoals analytic.thickness= 2.0<um> dx= 0.04 dy= 1.0

# [26] Post-Metal Contact Sinter: 550 C, 5 min in N2
diffuse temperature=550<C> time=5<min> N2

# [27] Inter-Layer Dielectric (ILD): Sputter 1000 nm anisotropic SiO2
deposit material=Oxide type=anisotropic thickness=1.0<um>

# [28-30] ILD Vias: Pattern MASK7, 1000 nm isotropic BOE oxide etch, strip resist
photo mask=MASK7 thickness=1.8<um>
etch material=Oxide type=isotropic thickness=1.0<um>
strip Photoresist

# [31-33] Metal 2 (300 nm Al): Refine lateral grid, deposit Al, pattern MASK8, etch Al, strip resist
mgoals analytic.thickness= 2.0<um> dx= 0.04 dy= 0.1
deposit material=Aluminum type=isotropic thickness=0.3<um>
photo mask=MASK8 thickness=1.5<um>
etch material=Aluminum type=anisotropic thickness=1.5<um>
strip Photoresist
mgoals analytic.thickness= 2.0<um> dx= 0.04 dy= 1.0

# ------------------------------------------------------------------------------
# SECTION 4: Final Remesh, Contact Tagging & TDR Export  [EDIT CONTACTS]
# ------------------------------------------------------------------------------
# Refine Silicon/Oxide interface mesh before exporting to sdevice
refinebox name= SiOxInterface \
    interface.mat.pairs= {Silicon Oxide} \
    min.normal.size= 0.005<um> \
    normal.growth.ratio= 1.2
grid remesh

# Tag electrical contacts (names MUST match ../Sdevice/template_des.cmd)
pdbSet Grid Contacts.In.Brep 0
contact name= contact1  box Aluminum xlo= -4.0<um> xhi= 0.6<um> ylo= 80.0<um>  yhi= 245.0<um>
contact name= contact2  box Aluminum xlo= -4.0<um> xhi= 0.6<um> ylo= 345.0<um> yhi= 455.0<um>
# Example third contact (uncomment if simulating a 3-terminal transistor):
# contact name= gate    box Aluminum xlo= -4.0<um> xhi= 0.6<um> ylo= 255.0<um> yhi= 335.0<um>
contact name= substrate bottom
contact list

# Export clean mesh with ambient Gas stripped -> ../Results/device_fps.tdr
struct tdr= "../Results/device" !Gas
puts "NRF Tapeout #2 sprocess simulation completed."
