# recreate.tcl - Recrée le projet Vivado filter dans ./vivado/
#
# Usage :
#   Vivado > Tools > Run Tcl Script... > recreate.tcl
#   ou en ligne de commande : vivado -mode batch -source recreate.tcl
#
# Attention : -force écrase le dossier vivado/ s'il existe déjà.

set origin_dir [file dirname [file normalize [info script]]]
set proj_name  filter
set proj_dir   $origin_dir/vivado

create_project $proj_name $proj_dir -part xc7a35tcpg236-1 -force
set_property target_language    VHDL [current_project]
set_property simulator_language VHDL [current_project]

# Sources de conception
add_files -norecurse [glob $origin_dir/src/*.vhd]
set_property top main [get_filesets sources_1]

# Contraintes (Basys3)
add_files -fileset constrs_1 -norecurse $origin_dir/constr/Basys3_Master.xdc

# Testbenches (optionnels : ajoutés seulement si sim/ contient des .vhd)
set sim_files [glob -nocomplain $origin_dir/sim/*.vhd]
if {[llength $sim_files] > 0} {
    add_files -fileset sim_1 -norecurse $sim_files
}

update_compile_order -fileset sources_1
