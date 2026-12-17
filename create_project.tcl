# Creates a ready-to-run Vivado project from the sources in this folder.
# In Vivado:  Tools > Run Tcl Script...  and pick this file
#   (or from a Tcl console: cd to this folder, then  source create_project.tcl)
# Part: Nexys A7-100T = xc7a100tcsg324-1
set here [file normalize [file dirname [info script]]]
create_project Door_Lock_Full $here/vivado_proj -part xc7a100tcsg324-1 -force

add_files -fileset sources_1 [glob $here/Door_Lock_Full.srcs/sources_1/new/*.vhd]
add_files -fileset constrs_1 $here/Door_Lock_Full.srcs/constrs_1/new/pinDefinition.xdc
add_files -fileset sim_1     $here/Door_Lock_Full.srcs/sim_1/new/tb_Door_Lock_Full.vhd

set_property top Door_Lock_Top       [get_filesets sources_1]
set_property top tb_Door_Lock_Full   [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Project ready. Run Simulation > Run Behavioral Simulation, then 'run all'."
