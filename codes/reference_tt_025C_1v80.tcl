read_liberty sky130_fd_sc_hd__tt_025C_1v80.lib
read_liberty avsdpll.sta.lib
read_liberty avsddac.lib
read_verilog vsdbabysoc.sta.v
link_design vsdbabysoc
read_sdc reference.sdc

report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
report_wns
report_tns
exit
