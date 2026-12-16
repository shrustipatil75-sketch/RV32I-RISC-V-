set script_dir [file dirname [file normalize [info script]]]
set root_dir [file normalize [file join $script_dir ..]]
set project_dir [file join $root_dir vivado_project]
if {[file exists $project_dir]} {
    error "Project directory already exists: $project_dir. Move it or choose a new path before recreating the project."
}

create_project rv32i_single_cycle $project_dir -part xc7a35tcpg236-1
set_property target_language VHDL [current_project]
set_property simulator_language Mixed [current_project]

set rtl_files [list \
    [file join $root_dir src rtl alu.vhd] \
    [file join $root_dir src rtl register_file.vhd] \
    [file join $root_dir src rtl immediate_generator.vhd] \
    [file join $root_dir src rtl instruction_decoder.vhd] \
    [file join $root_dir src rtl instruction_memory.vhd] \
    [file join $root_dir src rtl data_memory.vhd] \
    [file join $root_dir src rtl rv32i_single_cycle.vhd] \
    [file join $root_dir src rtl rv32i_pipeline.vhd]]
add_files -norecurse $rtl_files
set_property top rv32i_single_cycle [get_filesets sources_1]
foreach file_obj $rtl_files {
    set_property file_type {VHDL 2008} [get_files $file_obj]
}

set tb_file [file join $root_dir src tb tb_rv32i_single_cycle.vhd]
add_files -fileset sim_1 -norecurse $tb_file
set_property file_type {VHDL 2008} [get_files $tb_file]
set pipeline_tb_file [file join $root_dir src tb tb_rv32i_pipeline.vhd]
add_files -fileset sim_1 -norecurse $pipeline_tb_file
set_property file_type {VHDL 2008} [get_files $pipeline_tb_file]
set_property top tb_rv32i_single_cycle [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
add_files -fileset constrs_1 -norecurse [file join $script_dir clock_constraint.xdc]
puts "Created RV32I project at $project_dir"
