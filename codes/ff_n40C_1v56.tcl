read_liberty {/home/Pravallika/eda-src/open_pdks/sources/sky130_fd_sc_hd/timing/sky130_fd_sc_hd__ff_n40C_1v56.lib}
read_liberty output/sta/inputs/avsdpll.sta.lib
read_liberty src/lib/avsddac.lib
read_verilog output/sta/inputs/vsdbabysoc.sta.v
link_design vsdbabysoc
read_sdc {./custom_sweep.ZLBQ3X/custom.sdc}

report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
report_wns
report_tns
exit
