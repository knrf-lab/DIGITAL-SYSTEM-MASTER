library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Display: everything for the 8-digit 7-segment display in one block.
--
-- The 8 digits share ONE set of segment lines, so only one digit can be lit at a time.
-- We light them one after another, fast enough that the eye sees all 8 at once:
--   1. Scan counter: a free-running counter; its top 3 bits ('sel') pick the digit 0..7.
--      REFRESH_BITS = 17 -> each digit is on for 2^17 clocks = 1.31 ms, a full scan
--      takes 10.5 ms (about 95 Hz, inside Digilent's 60 Hz to 1 kHz range).
--   2. Choose the pattern for digit 'sel':
--        is_open   -> "bEnAr"  (BENAR, correct)
--        is_wrong  -> "SALAH"  (wrong)
--        otherwise -> the typed digits, newest on the right, '-' for empty slots
--        is_change -> also lights every decimal point
--   3. Output: AN(sel) = 0 selects the digit, SEG = pattern. Everything is ACTIVE LOW
--      on the Nexys A7, and registered so AN and SEG always change together.
--
-- Digit numbering: AN0 = rightmost digit ... AN7 = leftmost digit.

entity Display is
    Generic (
        REFRESH_BITS : integer := 17                     -- testbench uses 3 (fast scan)
    );
    Port (
        clk, rst  : in std_logic;
        is_open   : in std_logic;
        is_wrong  : in std_logic;
        is_change : in std_logic;
        entered   : in std_logic_vector(31 downto 0);     -- 8 typed digits, nibble 0 = newest
        count     : in integer range 0 to 8;              -- how many digits are typed
        AN        : out std_logic_vector(7 downto 0);     -- digit select, active low
        SEG       : out std_logic_vector(6 downto 0);     -- segments g f e d c b a, active low
        DP        : out std_logic                         -- decimal point, active low
    );
end Display;

architecture Behavioral of Display is

-- Segment patterns, written ACTIVE HIGH in the order g f e d c b a (1 = segment on)
type pattern_array is array (0 to 7) of std_logic_vector(6 downto 0);
constant BLANK : std_logic_vector(6 downto 0) := "0000000";
constant DASH  : std_logic_vector(6 downto 0) := "1000000";
--                                    AN7(left) ... AN0(right)
constant BENAR : pattern_array := ("1111100",   -- b
                                   "1111001",   -- E
                                   "1010100",   -- n
                                   "1110111",   -- A
                                   "1010000",   -- r
                                   BLANK, BLANK, BLANK);
constant SALAH : pattern_array := ("1101101",   -- S
                                   "1110111",   -- A
                                   "0111000",   -- L
                                   "1110111",   -- A
                                   "1110110",   -- H
                                   BLANK, BLANK, BLANK);

-- BCD digit to segment pattern
function digit_pattern(d : std_logic_vector(3 downto 0)) return std_logic_vector is
begin
    case d is
        when "0000" => return "0111111";   -- 0
        when "0001" => return "0000110";   -- 1
        when "0010" => return "1011011";   -- 2
        when "0011" => return "1001111";   -- 3
        when "0100" => return "1100110";   -- 4
        when "0101" => return "1101101";   -- 5
        when "0110" => return "1111101";   -- 6
        when "0111" => return "0000111";   -- 7
        when "1000" => return "1111111";   -- 8
        when "1001" => return "1101111";   -- 9
        when others => return BLANK;
    end case;
end function;

signal scan : unsigned(REFRESH_BITS + 2 downto 0) := (others => '0');   -- step 1: scan counter

begin
    process(rst, clk)
        variable sel     : integer range 0 to 7;                  -- which digit is lit now (0 = rightmost)
        variable pattern : std_logic_vector(6 downto 0);          -- what that digit shows
    begin
        if (rst = '1') then
            scan <= (others => '0');
            AN   <= (others => '1');                              -- all digits off
            SEG  <= (others => '1');
            DP   <= '1';
        elsif rising_edge(clk) then
            -- Step 1: advance the scan, take the top 3 bits as the digit number
            scan <= scan + 1;
            sel  := to_integer(scan(REFRESH_BITS + 2 downto REFRESH_BITS));

            -- Step 2: choose the pattern for digit 'sel'
            if (is_open = '1') then
                pattern := BENAR(7 - sel);
            elsif (is_wrong = '1') then
                pattern := SALAH(7 - sel);
            elsif (sel < count) then
                pattern := digit_pattern(entered(4*sel + 3 downto 4*sel));   -- digit typed in this slot
            else
                pattern := DASH;                                              -- slot still empty
            end if;

            -- Step 3: drive the board (active low)
            AN      <= (others => '1');
            AN(sel) <= '0';
            SEG     <= not pattern;
            DP      <= not is_change;                             -- all decimal points on in CHANGE_PW
        end if;
    end process;
end Behavioral;
