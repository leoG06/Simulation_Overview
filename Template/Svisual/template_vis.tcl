#!/usr/bin/env svisual
# ==============================================================================
# Sentaurus Visual (svisual) — Minimal Template Plotting Script
# ==============================================================================
# HOW TO USE THIS TEMPLATE:
#   - Interactive GUI : cd Svisual && svisual -s template_vis.tcl
#   - Headless PNGs   : cd Svisual && svisual -mesa -batchx -s template_vis.tcl
#
# Plots generated (saved to ../Results/):
#   1. 2D Wafer Material Layout & Doping (from ../Results/device_fps.tdr)
#   2. Example 1D I-V Curve: contact2 Current vs. contact1 Voltage (0 -> 5 V)
#      (from ../Results/sweep_c1_device_des.plt)
# ==============================================================================

lib::SetInfoDef 0

set script_dir  [file dirname [file normalize [info script]]]
set results_dir [file normalize "$script_dir/../Results"]

set fps_tdr "$results_dir/device_fps.tdr"
set plt_iv  "$results_dir/sweep_c1_device_des.plt"

# ------------------------------------------------------------------------------
# 1. 2D Structure & Doping Plot (from Sprocess output)
# ------------------------------------------------------------------------------
if {[file exists $fps_tdr]} {
    set ds_wafer [load_file $fps_tdr -name "Device_Structure"]
    set p_struct [create_plot -dataset $ds_wafer -name "Device_2D_Doping"]

    foreach mat [list_materials -dataset $ds_wafer] {
        catch { set_material_prop $mat -plot $p_struct -show_bulk -show_border }
    }
    catch { set_material_prop "Oxide"    -plot $p_struct -color "#b3e5fc" -hide_field }
    catch { set_material_prop "Aluminum" -plot $p_struct -color "#ffb300" -hide_field }

    set all_flds [list_fields -dataset $ds_wafer]
    if {[lsearch -exact $all_flds "NetActive"] >= 0} {
        set_field_prop "NetActive" -plot $p_struct -geom $ds_wafer \
            -show -show_bands -scale asinh
    } elseif {[lsearch -exact $all_flds "Phosphorus"] >= 0} {
        set_field_prop "Phosphorus" -plot $p_struct -geom $ds_wafer \
            -show -show_bands -scale log
    }

    set_plot_prop -plot $p_struct -not_keep_aspect_ratio -show_legend \
        -title "2D Device Structure & Doping"
    set_axis_prop -plot $p_struct -axis x -title {Depth X [um]}
    set_axis_prop -plot $p_struct -axis y -title {Lateral Position Y [um]}
    zoom_plot -plot $p_struct -reset

    catch {
        export_view "$results_dir/device_2d_doping.png" \
            -plots $p_struct -format PNG -resolution 1600x900 -overwrite
    }
}

# ------------------------------------------------------------------------------
# 2. 1D I-V Curve: contact2 TotalCurrent vs. contact1 OuterVoltage (0 -> 5 V)
# ------------------------------------------------------------------------------
if {[file exists $plt_iv]} {
    set ds_iv [load_file $plt_iv -name "Sweep_C1_IV"]
    set p_iv  [create_plot -1d -name "I_contact2_vs_V_contact1"]

    set c_iv [create_curve -plot $p_iv -dataset $ds_iv \
        -axisX "contact1 OuterVoltage" \
        -axisY "contact2 TotalCurrent" \
        -name "I_c2_vs_V_c1"]

    set_curve_prop $c_iv -plot $p_iv \
        -color "#1565c0" -line_style solid -line_width 2 \
        -show_markers -markers_type circle -markers_size 6 \
        -label {contact2 Current}

    set_axis_prop -plot $p_iv -axis x -title {contact1 Voltage [V]}
    set_axis_prop -plot $p_iv -axis y -title {contact2 Current [A/um]} -type linear
    set_plot_prop -plot $p_iv -show_grid -show_legend \
        -title {Example Sweep: contact2 Current vs. contact1 Voltage (0 to 5 V)}

    catch {
        export_view "$results_dir/I_contact2_vs_V_contact1.png" \
            -plots $p_iv -format PNG -resolution 1200x900 -overwrite
    }
}
