library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.Door_Lock_Pkg.all;

-- 8-digit 7-segment multiplexer for the Nexys A7.
-- The board shares ONE set of segment lines between all 8 digits, so only one
-- digit is lit at a time. We cycle through them fast enough that the eye sees all 8.
--
--   refresh counter (free running) -> top 3 bits pick the digit (0..7)
--   REFRESH_BITS = 17 -> each digit stays on 2^17 clocks = 1.31 ms, full scan ~10.5 ms (~95 Hz)
--
-- AN(k) = 0 selects the digit k (AN0 = rightmost). SEG / DP / AN are all ACTIVE LOW.
-- chars(0) is the LEFTMOST digit, so AN(k) shows chars(7-k).
-- Outputs are registered so SEG and AN always change together (no ghosting).

entity Seg7_Driver is
    Generic (
        REFRESH_BITS : integer := 17                      -- testbench uses a small value
    );
    Port (
        clk, rst : in std_logic;
        chars    : in char_array;
        dots     : in std_logic_vector(0 to 7);           -- index 0 = leftmost, '1' = on
        AN       : out std_logic_vector(7 downto 0);
        SEG      : out std_logic_vector(6 downto 0);      -- SEG(0)=CA ... SEG(6)=CG
        DP       : out std_logic
    );
end Seg7_Driver;

architecture Behavioral of Seg7_Driver is
signal cnt : unsigned(REFRESH_BITS+2 downto 0) := (others => '0');
begin
    process(rst, clk)
        variable sel : integer range 0 to 7;
    begin
        if (rst = '1') then
            cnt <= (others => '0');
            AN  <= (others => '1');                       -- all digits off
            SEG <= (others => '1');
            DP  <= '1';
        elsif rising_edge(clk) then
            cnt <= cnt + 1;
            sel := to_integer(cnt(REFRESH_BITS+2 downto REFRESH_BITS));   -- digit being shown now
            AN       <= (others => '1');
            AN(sel)  <= '0';
            SEG      <= char_to_seg(chars(7 - sel));
            DP       <= not dots(7 - sel);
        end if;
    end process;
end Behavioral;
