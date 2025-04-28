create_clock -name clk_27 -period 37.037 [get_ports {clk_27}]
create_clock -name clk_serdes -period 2.6936 [get_nets {clk_serdes}]
create_generated_clock -name clk_pixel -source [get_nets {clk_serdes}] -divide_by 5 [get_nets {clk_pixel}]

set_clock_groups -asynchronous -group [get_clocks {clk_27}] -group [get_clocks {clk_serdes}]
