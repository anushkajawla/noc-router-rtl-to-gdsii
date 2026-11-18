# NoC Router — Initial Timing Constraints
# Technology: Nangate45
# Clock target: 200 MHz

# Primary clock
create_clock -name core_clk -period 5.000 [get_ports clk]

# Clock uncertainty
set_clock_uncertainty 0.100 [get_clocks core_clk]

# Input delay for non-clock inputs
set_input_delay 0.500 -clock core_clk \
    [get_ports {rst_n current_x* current_y* in_valid* in_vc* in_data* out_ready*}]

# Output delay
set_output_delay 0.500 -clock core_clk \
    [get_ports {in_ready* out_valid* out_data*}]
