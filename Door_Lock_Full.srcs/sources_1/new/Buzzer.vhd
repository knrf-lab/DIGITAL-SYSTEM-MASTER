library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Buzzer: sound for a PASSIVE piezo on Pmod JA pin 1.
--
-- A passive piezo has no oscillator inside: a steady 3.3 V only gives a click.
-- To get a tone, this block toggles the pin itself (a square wave):
--     door opens (is_open goes 0 -> 1)   -> HIGH tone, 2 kHz, for 0.3 s  ("correct")
--     wrong password (is_wrong 0 -> 1)   -> LOW tone, 400 Hz, for 0.6 s  ("wrong")
--
-- Two counters do all the work:
--   remaining : how many clocks the beep still lasts (counts down to 0)
--   tone_cnt  : counts to HALF; at HALF the pin flips, so frequency = 100 MHz / (2 x HALF)
--               2 kHz  -> HALF = 25,000      400 Hz -> HALF = 125,000
--
-- Because it reacts to the CHANGE (0 -> 1), staying in a state never repeats the beep.
-- Wiring: buzzer (+) to JA pin 1, buzzer (-) to a GND pin of JA (pin 5 or 11).

entity Buzzer is
    Generic (
        HALF_OK   : integer := 25000;          -- half period of the high tone, in clocks
        HALF_FAIL : integer := 125000;         -- half period of the low tone, in clocks
        LEN_OK    : integer := 30000000;       -- high tone length: 0.3 s
        LEN_FAIL  : integer := 60000000        -- low tone length: 0.6 s
    );
    Port (
        clk, rst : in std_logic;
        is_open  : in std_logic;
        is_wrong : in std_logic;
        tone     : out std_logic                     -- square wave to the piezo
    );
end Buzzer;

architecture Behavioral of Buzzer is
signal open_prev, wrong_prev : std_logic := '0';               -- last clock's values, to spot 0 -> 1
signal remaining : integer range 0 to LEN_FAIL := 0;           -- clocks left in the current beep
signal half      : integer range 1 to HALF_FAIL := HALF_OK;    -- half period of the current tone
signal tone_cnt  : integer range 0 to HALF_FAIL := 0;          -- position inside the half period
signal buzz      : std_logic := '0';
begin
    tone <= buzz;

    process(rst, clk)
    begin
        if (rst = '1') then
            open_prev  <= '0';
            wrong_prev <= '0';
            remaining  <= 0;
            half       <= HALF_OK;
            tone_cnt   <= 0;
            buzz       <= '0';
        elsif rising_edge(clk) then
            open_prev  <= is_open;
            wrong_prev <= is_wrong;

            if (is_open = '1' and open_prev = '0') then          -- door just opened: start high tone
                remaining <= LEN_OK;    half <= HALF_OK;    tone_cnt <= 0;    buzz <= '0';
            elsif (is_wrong = '1' and wrong_prev = '0') then     -- just denied: start low tone
                remaining <= LEN_FAIL;  half <= HALF_FAIL;  tone_cnt <= 0;    buzz <= '0';
            elsif (remaining > 0) then                           -- beep in progress
                remaining <= remaining - 1;
                if (tone_cnt = half - 1) then                    -- half period done: flip the pin
                    tone_cnt <= 0;
                    buzz     <= not buzz;
                else
                    tone_cnt <= tone_cnt + 1;
                end if;
            else                                                 -- silent
                tone_cnt <= 0;
                buzz     <= '0';
            end if;
        end if;
    end process;
end Behavioral;
