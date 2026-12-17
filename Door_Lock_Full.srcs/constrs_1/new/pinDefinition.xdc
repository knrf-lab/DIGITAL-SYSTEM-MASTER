## Nexys A7-100T pin constraints for the extended door lock.
## Lines marked [NEW] were added on top of the 65-point baseline.
## IMPORTANT: the [NEW] pins were written from the Digilent Nexys A7-100T master XDC.
## Before programming, compare them with your own working XDC / the Digilent master file.

## Clock 100 MHz
set_property PACKAGE_PIN E3 [get_ports CLK100MHZ]
set_property IOSTANDARD LVCMOS33 [get_ports CLK100MHZ]
create_clock -period 10.000 -name sys_clk [get_ports CLK100MHZ]

## Reset (CPU_RESET, active-low)
set_property PACKAGE_PIN C12 [get_ports CPU_RESETN]
set_property IOSTANDARD LVCMOS33 [get_ports CPU_RESETN]

## Buttons
set_property PACKAGE_PIN N17 [get_ports BTNC]
set_property PACKAGE_PIN M18 [get_ports BTNU]
set_property PACKAGE_PIN P18 [get_ports BTND]
set_property PACKAGE_PIN P17 [get_ports BTNL]   ;# [NEW] change password
set_property PACKAGE_PIN M17 [get_ports BTNR]   ;# [NEW] override
set_property IOSTANDARD LVCMOS33 [get_ports {BTNC BTNU BTND BTNL BTNR}]

## Switches SW[3:0] (digit input)
set_property PACKAGE_PIN J15 [get_ports {SW[0]}]
set_property PACKAGE_PIN L16 [get_ports {SW[1]}]
set_property PACKAGE_PIN M13 [get_ports {SW[2]}]
set_property PACKAGE_PIN R15 [get_ports {SW[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW[*]}]

## LEDs LED[15:0]
set_property PACKAGE_PIN H17 [get_ports {LED[0]}]
set_property PACKAGE_PIN K15 [get_ports {LED[1]}]
set_property PACKAGE_PIN J13 [get_ports {LED[2]}]
set_property PACKAGE_PIN N14 [get_ports {LED[3]}]
set_property PACKAGE_PIN R18 [get_ports {LED[4]}]
set_property PACKAGE_PIN V17 [get_ports {LED[5]}]
set_property PACKAGE_PIN U17 [get_ports {LED[6]}]
set_property PACKAGE_PIN U16 [get_ports {LED[7]}]
set_property PACKAGE_PIN V16 [get_ports {LED[8]}]
set_property PACKAGE_PIN T15 [get_ports {LED[9]}]
set_property PACKAGE_PIN U14 [get_ports {LED[10]}]
set_property PACKAGE_PIN T16 [get_ports {LED[11]}]
set_property PACKAGE_PIN V15 [get_ports {LED[12]}]
set_property PACKAGE_PIN V14 [get_ports {LED[13]}]
set_property PACKAGE_PIN V12 [get_ports {LED[14]}]
set_property PACKAGE_PIN V11 [get_ports {LED[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[*]}]

## [NEW] 7-segment display: segments (active low). SEG[0]=CA ... SEG[6]=CG
set_property PACKAGE_PIN T10 [get_ports {SEG[0]}]
set_property PACKAGE_PIN R10 [get_ports {SEG[1]}]
set_property PACKAGE_PIN K16 [get_ports {SEG[2]}]
set_property PACKAGE_PIN K13 [get_ports {SEG[3]}]
set_property PACKAGE_PIN P15 [get_ports {SEG[4]}]
set_property PACKAGE_PIN T11 [get_ports {SEG[5]}]
set_property PACKAGE_PIN L18 [get_ports {SEG[6]}]
set_property PACKAGE_PIN H15 [get_ports DP]
set_property IOSTANDARD LVCMOS33 [get_ports {SEG[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports DP]

## [NEW] 7-segment display: digit selects AN[7:0] (active low, AN0 = rightmost)
set_property PACKAGE_PIN J17 [get_ports {AN[0]}]
set_property PACKAGE_PIN J18 [get_ports {AN[1]}]
set_property PACKAGE_PIN T9  [get_ports {AN[2]}]
set_property PACKAGE_PIN J14 [get_ports {AN[3]}]
set_property PACKAGE_PIN P14 [get_ports {AN[4]}]
set_property PACKAGE_PIN T14 [get_ports {AN[5]}]
set_property PACKAGE_PIN K2  [get_ports {AN[6]}]
set_property PACKAGE_PIN U13 [get_ports {AN[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {AN[*]}]

## [NEW] Passive piezo buzzer on Pmod JA pin 1.
## Wiring: buzzer (+) -> JA pin 1 (C17),  buzzer (-) -> JA pin 5 (GND)  (same Pmod header)
set_property PACKAGE_PIN C17 [get_ports BUZZER]
set_property IOSTANDARD LVCMOS33 [get_ports BUZZER]
