set project_dir [get_property DIRECTORY [current_project]]
set_property top rv32i_single_cycle [get_filesets sources_1]
update_compile_order -fileset sources_1
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
open_run synth_1
report_utilization -file [file join $project_dir single_cycle_utilization.rpt]
report_timing_summary -file [file join $project_dir single_cycle_timing.rpt]
