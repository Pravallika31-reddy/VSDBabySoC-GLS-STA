read_liberty "$::env(HOME)/eda-src/open_pdks/sources/sky130_fd_sc_hd/timing/sky130_fd_sc_hd__ss_n40C_1v35.lib"
read_liberty avsdpll.sta.lib
read_liberty avsddac.lib
read_verilog vsdbabysoc.sta.v
link_design vsdbabysoc
read_sdc custom.sdc

report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
report_wns
report_tns

report_checks -path_delay max -fields {slew cap input_pins fanout}
report_checks -path_delay min -fields {slew cap input_pins fanout}
exit
