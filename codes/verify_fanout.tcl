read_liberty "$::env(HOME)/eda-src/open_pdks/sources/sky130_fd_sc_hd/timing/sky130_fd_sc_hd__ss_n40C_1v35.lib"
read_liberty avsdpll.sta.lib
read_liberty avsddac.lib
read_verilog vsdbabysoc.sta.v
link_design vsdbabysoc
read_sdc custom.sdc

report_checks -path_delay max -fields {fanout capacitance slew nets} -digits 4
report_wns
report_tns
exit
