# Door_Lock_Full: alternative implementation of all optional features

Built on the `final-project-65` baseline (Debouncer unchanged). This is a **reference to compare against your own version**, not a replacement for it.

## Status of this code

- Compiles and simulates in GHDL under both VHDL-93 and VHDL-2008. The testbench `tb_Door_Lock_Full` runs 55 checks and ends with `ALL TESTS PASSED`. I also broke the design on purpose to confirm the testbench catches mistakes.
- **Not synthesized in Vivado and not run on a board.** Expect to check pins, timing and the display on real hardware yourselves.
- The new pins (BTNL, BTNR, 7-segment, Pmod JA1) were written from memory of the Digilent master XDC. Compare them with your own working XDC before programming.

## How to open it

1. Copy this whole folder to the lab PC.
2. In Vivado: `Tools > Run Tcl Script...` and choose `create_project.tcl`. It makes the project for part `xc7a100tcsg324-1`.
3. Simulation: `Run Simulation > Run Behavioral Simulation`, then `run all`. Look for `ALL TESTS PASSED` in the console.

Or add the files by hand: everything in `Door_Lock_Full.srcs/sources_1/new`, the XDC as constraints, and the testbench under simulation sources. Top = `Door_Lock_Top`.

## Files

| File | Role | New or changed |
|---|---|---|
| `Door_Lock_Pkg.vhd` | State type, character codes, segment decoder, default password function | New |
| `Debouncer.vhd` | Synchronizer, debounce, edge pulse | Unchanged |
| `Lock_FSM.vhd` | Control FSM + datapath | Changed: +CHANGE_PW state, override, timeout input, 8 digits |
| `Auto_Lock_Timer.vhd` | Counts while UNLOCKED, gives a timeout pulse | New |
| `Display_Ctrl.vhd` | Chooses what the display shows | New |
| `Seg7_Driver.vhd` | 8-digit multiplexer | New |
| `Buzzer_Ctrl.vhd` | Tone generator for a passive piezo | New |
| `Door_Lock_Top.vhd` | Wiring, 5 debouncers | Changed |
| `pinDefinition.xdc` | Pin map, `[NEW]` lines marked | Changed |
| `tb_Door_Lock_Full.vhd` | Self-checking testbench | New |

## Board controls

| Control | Action |
|---|---|
| SW[3:0] + BTNC | Type one BCD digit and confirm it |
| BTNC after 8 digits | Submit |
| BTND | Clear entry, or cancel a password change |
| BTNU | Lock |
| BTNL | Change password (only while UNLOCKED) |
| BTNR | Override: unlock without the password (not while already open) |
| LED12 | Change-password mode |
| 7-segment | Typed digits, then `bEnAr` or `SALAH` |

## Design choices to compare with yours

Each row is a place where two reasonable designs can differ. Check what you chose.

| Topic | What this version does | Alternatives to discuss |
|---|---|---|
| Change-password trigger | A dedicated button (BTNL), allowed only from UNLOCKED. | A button combination or a held press. A combo needs a 2-input AND of debounced levels, and the Debouncer only gives pulses, so you would need a level output too. |
| Change-password commit | The 8th digit stores the new password immediately. No confirmation step. | Type it twice and compare, or add a READY-style submit. Safer, more states. |
| Change-password cancel | BTND returns to UNLOCKED with the old password kept. | No cancel at all. |
| Password persistence | Volatile: reset or power cycle restores 1-2-3-4-5-6-7-8. | Block RAM or flash storage (more work). |
| Override | One BTNR press from LOCKED, ENTERING, READY or DENIED. Clears any half-typed entry. | A combo, or only from LOCKED. |
| Auto-lock | Separate `Auto_Lock_Timer`; it runs only in UNLOCKED. CHANGE_PW pauses it, and it restarts fully afterwards. | Timer inside the FSM, or keep running during CHANGE_PW. |
| Auto-lock proof | LED15 comes back on after x = 5 s. | Show a countdown on the display. |
| Display layout | Calculator style: newest digit on the right, `-` for empty slots. | Left-aligned digits, or masking typed digits with `-` for security. |
| BENAR / SALAH | Shown for as long as the state lasts (UNLOCKED or DENIED). No message timer, so the display is a pure function of the state. | Show it for a fixed 2 s, then return to the digits. |
| Decimal points | All on while changing the password. | Another LED only. |
| Display refresh | 17-bit counter, each digit 1.3 ms, full scan about 95 Hz. Outputs are registered. | Faster or slower scan; combinational outputs. |
| Buzzer trigger | Fires when the state changes into UNLOCKED or DENIED, so holding a state never re-beeps. Override and a finished password change also beep. | Level-based trigger; a different pattern. |
| Buzzer sound | 2 kHz for 0.3 s (correct), 400 Hz for 0.6 s (wrong). | Two short beeps for wrong, PWM volume control. |
| Code structure | Shared package; direct entity instantiation in the top; `make_default_password(n)` builds the default for any digit count (max 8 for the display). | Component declarations as in the baseline; a constant such as `x"12345678"`. |

## About the buzzer

A passive piezo only sounds when its pin toggles. A steady 3.3 V gives a single click. `Buzzer_Ctrl` makes the square wave. Tone = 100 MHz / (2 x HALF), so HALF = 25,000 gives 2 kHz.

Wiring: buzzer + to Pmod JA pin 1, buzzer - to a GND pin on the same Pmod. Use the GND pin, not the 3.3 V pin. An **active** buzzer (with a built-in oscillator) would also work with this code, but it would just sound at its own fixed pitch.

## Known limits

- `N_DIGITS` must be between 2 and 8 (the display has 8 positions and the shift slice needs at least 2 digits).
- The 7-segment letters are approximations: `b`, `n`, `r` are lowercase, and S looks like 5.
- The testbench scales time down (5000-clock auto-lock, short debounce). On the board the defaults are 10 ms debounce and a 5 s auto-lock.
