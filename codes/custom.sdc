create_clock -name pll_clk -period 12.25 [get_pins pll/CLK]
set_clock_uncertainty -setup 0.25 [get_clocks pll_clk]
set_clock_uncertainty -hold  0.08 [get_clocks pll_clk]
