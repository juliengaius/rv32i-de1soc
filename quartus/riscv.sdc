# 50 MHz board clock; the VGA adapter's PLL clocks are derived automatically
create_clock -name CLOCK_50 -period 20.000 [get_ports CLOCK_50]
derive_pll_clocks
derive_clock_uncertainty
