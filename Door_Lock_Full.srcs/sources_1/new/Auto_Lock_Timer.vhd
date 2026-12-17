library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Auto-lock timer.
-- While 'enable' = 1 (door is UNLOCKED) it counts clock cycles. After
-- CLOCKS_TO_LOCK cycles it gives ONE 1-clock 'timeout' pulse; the FSM then
-- re-locks the door. When 'enable' = 0 the counter is cleared, so the full
-- time restarts every time the door is unlocked again.
--
-- Default: 500,000,000 clocks x 10 ns = 5 s  (requirement: x must be > 3 s).
-- The visible proof on the board is LED15 (LOCKED) turning back on.

entity Auto_Lock_Timer is
    Generic (
        CLOCKS_TO_LOCK : integer := 500000000
    );
    Port (
        clk, rst : in std_logic;
        enable   : in std_logic;
        timeout  : out std_logic
    );
end Auto_Lock_Timer;

architecture Behavioral of Auto_Lock_Timer is
signal count : integer range 0 to CLOCKS_TO_LOCK := 0;
begin
    process(rst, clk)
    begin
        if (rst = '1') then
            count   <= 0;
            timeout <= '0';
        elsif rising_edge(clk) then
            timeout <= '0';
            if (enable = '1') then
                if (count = CLOCKS_TO_LOCK - 1) then
                    timeout <= '1';              -- time is up
                    count   <= 0;
                else
                    count <= count + 1;
                end if;
            else
                count <= 0;                      -- not unlocked: keep timer cleared
            end if;
        end if;
    end process;
end Behavioral;
