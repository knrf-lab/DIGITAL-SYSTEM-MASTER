library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Buttons: ONE debouncer shared by all 5 push buttons.
--
-- Output: one pulse, exactly ONE clock long, each time a button is pressed,
-- however long it is held and however much its contacts bounce.
--
-- How it works (3 steps, all 5 buttons at once as a 5-bit vector):
--   1. Synchronize: two flip-flops bring the buttons into the 100 MHz clock domain
--      (a button can change at any moment, right on a clock edge).
--   2. Sample slowly: one counter makes a "tick" every 10 ms. Only on that tick are
--      the buttons copied into 'stable'. Contact bounce lasts less than 10 ms, so
--      'stable' changes at most once per press.
--   3. Edge detect: 'stable_prev' is 'stable' one clock later.
--      pulse = stable AND NOT stable_prev  ->  '1' only in the first clock after a press.
--
-- Bit order of btn_in / pulse:  4 = BTNC, 3 = BTNU, 2 = BTND, 1 = BTNL, 0 = BTNR

entity Buttons is
    Generic (
        DEBOUNCE_COUNT : integer := 1000000          -- 1,000,000 clocks x 10 ns = 10 ms (testbench uses 4)
    );
    Port (
        clk, rst : in std_logic;
        btn_in   : in std_logic_vector(4 downto 0);   -- raw buttons from the board
        pulse    : out std_logic_vector(4 downto 0)   -- 1-clock press pulses
    );
end Buttons;

architecture Behavioral of Buttons is

signal sync_0, sync_1 : std_logic_vector(4 downto 0) := (others => '0');  -- step 1: synchronizer
signal stable         : std_logic_vector(4 downto 0) := (others => '0');  -- step 2: sampled buttons
signal stable_prev    : std_logic_vector(4 downto 0) := (others => '0');  -- step 3: one clock delayed
signal tick_count     : integer range 0 to DEBOUNCE_COUNT - 1 := 0;       -- 10 ms tick counter

begin
    process(rst, clk)
    begin
        if (rst = '1') then
            sync_0      <= (others => '0');
            sync_1      <= (others => '0');
            stable      <= (others => '0');
            stable_prev <= (others => '0');
            tick_count  <= 0;
            pulse       <= (others => '0');
        elsif rising_edge(clk) then
            -- Step 1: synchronizer
            sync_0 <= btn_in;
            sync_1 <= sync_0;

            -- Step 2: sample the buttons once every DEBOUNCE_COUNT clocks
            if (tick_count = DEBOUNCE_COUNT - 1) then
                tick_count <= 0;
                stable     <= sync_1;
            else
                tick_count <= tick_count + 1;
            end if;

            -- Step 3: rising-edge detector (pressed now, not pressed one clock ago)
            stable_prev <= stable;
            pulse       <= stable and not stable_prev;
        end if;
    end process;
end Behavioral;
