# Digital Door Lock: streamlined version (branch `final-streamlined`)

Same behaviour as `final-100-score`, rebuilt as **4 blocks instead of 10** so the elaborated schematic is easy to dissect.

| Block (instance) | File | What it does |
|---|---|---|
| Buttons (`BTN`) | `Buttons.vhd` | ONE debouncer for all 5 buttons: 2-FF synchronizer, a 10 ms sampling tick, edge detector. Gives a 1-clock pulse per press. |
| Lock_FSM (`FSM`) | `Lock_FSM.vhd` | 6-state Moore FSM + datapath (BCD check, 32-bit shift register, password register, comparator, digit counter) + the auto-lock timer (counts only in UNLOCKED, 5 s). |
| Display (`DSP`) | `Display.vhd` | Everything for the 7-segment display: scan counter, choose the pattern (digits, bEnAr, SALAH, dashes), drive AN/SEG/DP. |
| Buzzer (`BZ`) | `Buzzer.vhd` | Two counters make a square wave for the passive piezo: 2 kHz for 0.3 s (correct), 400 Hz for 0.6 s (wrong). |
| Top | `Door_Lock_Top.vhd` | Wires the 4 blocks to the board and decodes the 4 status LEDs. |

## What changed from `final-100-score`

- 5 `Debouncer` instances became **one `Buttons` block** with a single shared 10 ms counter.
- `Auto_Lock_Timer` moved **inside `Lock_FSM`** (one counter, the `timer` signal).
- `Display_Ctrl` + `Seg7_Driver` became **one `Display` block**, with the segment patterns written directly in it.
- `Buzzer_Ctrl` became `Buzzer`, driven by two simple status bits (`is_open`, `is_wrong`).
- The package `Door_Lock_Pkg` is gone: no shared types are needed any more. The digit count is fixed at 8, and the default password is a plain constant, `x"12345678"`.

## Uploading to the branch

**Delete these 6 old files** from `Door_Lock_Full.srcs/sources_1/new/`, or Vivado will still compile them:
`Debouncer.vhd`, `Auto_Lock_Timer.vhd`, `Display_Ctrl.vhd`, `Seg7_Driver.vhd`, `Buzzer_Ctrl.vhd`, `Door_Lock_Pkg.vhd`

Then add or replace the 5 sources in this folder, plus `sim_1/new/tb_Door_Lock_Full.vhd`, this README, and the unchanged `pinDefinition.xdc` and `create_project.tcl`.

## Running it

1. Vivado: **Tools > Run Tcl Script...** and pick `create_project.tcl` (part `xc7a100tcsg324-1`).
2. **Run Behavioral Simulation**, then in the Tcl Console: `restart`, `log_wave -r /`, `run all`.
3. Expect 55 `PASS:` lines and `ALL TESTS PASSED` at about 168 us. Already checked in GHDL under VHDL-93 and VHDL-2008.
4. Synthesize, implement, generate the bitstream and program the board. The controls are unchanged (see the operator manual).

The pin constraints are unchanged and match Digilent's Nexys A7-100T master XDC.
