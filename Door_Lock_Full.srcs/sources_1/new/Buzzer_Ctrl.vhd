library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.Door_Lock_Pkg.all;

-- Audio feedback for a PASSIVE piezo buzzer.
--
-- A passive buzzer has no internal oscillator: it only makes a tone when the
-- pin toggles. A steady 3.3 V gives just a click. So this block makes a square
-- wave itself:
--     door becomes UNLOCKED -> HIGH tone (2 kHz) for 0.3 s  ("correct")
--     door becomes DENIED   -> LOW  tone (400 Hz) for 0.6 s ("wrong")
-- Tone frequency = clock / (2 x HALF), so HALF = number of clocks per half period.
--   2 kHz : 100 MHz / (2 x 25,000)  -> HALF_OK   = 25000
--   400 Hz: 100 MHz / (2 x 125,000) -> HALF_FAIL = 125000
-- LEN_* = how long the beep lasts, in clock cycles (30e6 = 0.3 s).
--
-- Wiring: buzzer (+) to Pmod JA pin 1, buzzer (-) to a GND pin of the same Pmod.
-- The beep is triggered by the state CHANGING, so holding a state never re-beeps.

entity Buzzer_Ctrl is
    Generic (
        HALF_OK   : integer := 25000;
        HALF_FAIL : integer := 125000;
        LEN_OK    : integer := 30000000;
        LEN_FAIL  : integer := 60000000
    );
    Port (
        clk, rst : in std_logic;
        state    : in lock_state_t;
        buzzer   : out std_logic
    );
end Buzzer_Ctrl;

architecture Behavioral of Buzzer_Ctrl is
signal prev_state : lock_state_t := LOCKED;
signal remaining  : integer range 0 to 2**30 := 0;   -- clocks left in the beep
signal half       : integer range 1 to 2**30 := HALF_OK;
signal tone_cnt   : integer range 0 to 2**30 := 0;
signal buzz       : std_logic := '0';
begin
    buzzer <= buzz;

    process(rst, clk)
    begin
        if (rst = '1') then
            prev_state <= LOCKED;
            remaining  <= 0;
            tone_cnt   <= 0;
            half       <= HALF_OK;
            buzz       <= '0';
        elsif rising_edge(clk) then
            prev_state <= state;

            if (state = UNLOCKED and prev_state /= UNLOCKED) then
                remaining <= LEN_OK;   half <= HALF_OK;   tone_cnt <= 0;  buzz <= '0';
            elsif (state = DENIED and prev_state /= DENIED) then
                remaining <= LEN_FAIL; half <= HALF_FAIL; tone_cnt <= 0;  buzz <= '0';
            elsif (remaining > 0) then
                remaining <= remaining - 1;
                if (tone_cnt >= half - 1) then       -- half period over: flip the pin
                    tone_cnt <= 0;
                    buzz     <= not buzz;
                else
                    tone_cnt <= tone_cnt + 1;
                end if;
            else
                buzz     <= '0';                      -- silent and low when idle
                tone_cnt <= 0;
            end if;
        end if;
    end process;
end Behavioral;
