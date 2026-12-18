#!/usr/bin/env svisual
# ==============================================================================
# Sentaurus Visual (svisual) — Example: Simple Transistor Visualization
# ==============================================================================
# Derived From : ../Template/Svisual/template_vis.tcl
# HOW TO RUN:
#   - Interactive GUI : cd Svisual && svisual -s simple_transistor_vis.tcl
#   - Headless PNGs   : cd Svisual && svisual -mesa -batchx -s simple_transistor_vis.tcl
#
# Plots generated (saved to ../Results/):
#   1. 2D Wafer Material Layout    -> simple_transistor_2d_materials.png
#   2. 2D Wafer Doping Profile     -> simple_transistor_2d_doping.png
#   3. Id vs. Vds (Vgs = -2 V)     -> simple_transistor_Id_vs_Vds.png
# ==============================================================================

lib::SetInfoDef 0

set script_dir  [file dirname [file normalize [info script]]]
set results_dir [file normalize "$script_dir/../Results"]

set fps_tdr  "$results_dir/simple_transistor_fps.tdr"
set plt_vgm2 "$results_dir/IdVd_Vgm2_simple_transistor_des.plt"

# ------------------------------------------------------------------------------
# 1. 2D Material Layout Plot (from Sprocess output)
# ------------------------------------------------------------------------------
if {[file exists $fps_tdr]} {
    set ds_mat [load_file $fps_tdr -name "SimpleTransistor_Materials"]
    set p_mat  [create_plot -dataset $ds_mat -name "SimpleTransistor_2D_Materials"]

    foreach fld [list_fields -dataset $ds_mat] {
        catch { set_field_prop $fld -plot $p_mat -hide }
    }
    foreach mat [list_materials -dataset $ds_mat] {
        catch { set_material_prop $mat -plot $p_mat -show_bulk -show_border -hide_field }
    }
    catch { set_material_prop "Silicon"  -plot $p_mat -color "#cfd8dc" -border_color "#37474f" -border_width 2 }
    catch { set_material_prop "Oxide"    -plot $p_mat -color "#4fc3f7" -border_color "#01579b" -border_width 2 }
    catch { set_material_prop "Aluminum" -plot $p_mat -color "#ffb300" -border_color "#e65100" -border_width 2 }

    set_plot_prop -plot $p_mat -not_keep_aspect_ratio -hide_legend \
        -title "2D Wafer Material Layout (Gray = Silicon, Blue = Oxide, Gold = Aluminum)"
    set_axis_prop -plot $p_mat -axis x -title {Depth X [um]}
    set_axis_prop -plot $p_mat -axis y -title {Lateral Position Y [um]}
    zoom_plot -plot $p_mat -reset

    catch {
        export_view "$results_dir/simple_transistor_2d_materials.png" \
            -plots $p_mat -format PNG -resolution 1600x900 -overwrite
    }

    # --------------------------------------------------------------------------
    # 2. 2D Doping Concentration Plot (from Sprocess output)
    # --------------------------------------------------------------------------
    set ds_dop [load_file $fps_tdr -name "SimpleTransistor_Doping"]
    set p_dop  [create_plot -dataset $ds_dop -name "SimpleTransistor_2D_Doping"]
    select_plots $p_dop

    foreach mat [list_materials -dataset $ds_dop] {
        catch { set_material_prop $mat -plot $p_dop -show_bulk -show_border }
    }
    catch { set_material_prop "Oxide"    -plot $p_dop -color "#b3e5fc" -hide_field }
    catch { set_material_prop "Aluminum" -plot $p_dop -color "#ffb300" -hide_field }

    set all_flds [list_fields -dataset $ds_dop]
    if {[lsearch -exact $all_flds "NetActive"] >= 0} {
        set_field_prop "NetActive" -plot $p_dop -geom $ds_dop \
            -show -show_bands -scale asinh \
            -min_fixed -min -1.0e16 -max_fixed -max 1.0e19
        set dop_title "2D Wafer Net Active Doping Concentration (NetActive)"
    } elseif {[lsearch -exact $all_flds "Phosphorus"] >= 0} {
        set_field_prop "Phosphorus" -plot $p_dop -geom $ds_dop \
            -show -show_bands -scale log \
            -min_fixed -min 1.0e14 -max_fixed -max 1.0e19
        set dop_title "2D Wafer Phosphorus Doping Concentration"
    }

    set_plot_prop -plot $p_dop -not_keep_aspect_ratio -show_legend -title $dop_title
    set_axis_prop -plot $p_dop -axis x -title {Depth X [um]}
    set_axis_prop -plot $p_dop -axis y -title {Lateral Position Y [um]}
    zoom_plot -plot $p_dop -window {-3.0 0.0 20.5 500.0}

    catch {
        export_view "$results_dir/simple_transistor_2d_doping.png" \
            -plots $p_dop -format PNG -resolution 1600x900 -overwrite
    }
}

# ------------------------------------------------------------------------------
# 3. 1D Output Curves: Drain Current (Id) vs. Drain-Source Voltage (Vds)
# ------------------------------------------------------------------------------
set p_iv [create_plot -1d -name "Id_vs_Vds"]

set sweep_specs [list \
    [list $plt_vgm2 "IdVd_Vgm2" "#6a1b9a" "circle" {Vgs = -2 V}] \
]

foreach spec $sweep_specs {
    lassign $spec plt_file cname color marker label_txt
    if {[file exists $plt_file]} {
        set ds [load_file $plt_file]
        set c [create_curve -plot $p_iv -dataset $ds \
            -axisX "drain OuterVoltage" \
            -axisY "drain TotalCurrent" \
            -name $cname]
        set_curve_prop $c -plot $p_iv \
            -color $color -line_style solid -line_width 2 \
            -show_markers -markers_type $marker -markers_size 6 \
            -label $label_txt
    }
}

set_axis_prop -plot $p_iv -axis x -title {Drain-Source Voltage Vds [V]}
set_axis_prop -plot $p_iv -axis y -title {Drain Current Id [A/um]} -type linear
set_plot_prop -plot $p_iv -show_grid -show_legend \
    -title {Simple Transistor Output Curve: Id vs. Vds (Vgs = -2 V)}

catch {
    export_view "$results_dir/simple_transistor_Id_vs_Vds.png" \
        -plots $p_iv -format PNG -resolution 1200x900 -overwrite
}
