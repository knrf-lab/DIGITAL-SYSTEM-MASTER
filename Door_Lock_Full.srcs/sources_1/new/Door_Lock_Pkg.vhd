library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Shared definitions for the whole project:
--   * lock_state_t   : FSM state type (shared by Lock_FSM, Display_Ctrl, Buzzer_Ctrl)
--   * char codes     : what each 7-segment position should show (digits, letters, dash, blank)
--   * char_to_seg    : converts a char code into the 7 segment lines (active low)
--   * make_default_password : builds 1-2-3-4-... for any number of digits

package Door_Lock_Pkg is

    type lock_state_t is (LOCKED, ENTERING, READY, UNLOCKED, DENIED, CHANGE_PW);

    -- One 7-segment position = one 5-bit character code.
    --   0..9 = digits 0..9        (the BCD digit itself, zero-extended)
    subtype char_t is std_logic_vector(4 downto 0);
    constant CH_B     : char_t := "01010";   -- shown as 'b'
    constant CH_E     : char_t := "01011";
    constant CH_N     : char_t := "01100";   -- shown as 'n'
    constant CH_A     : char_t := "01101";
    constant CH_R     : char_t := "01110";   -- shown as 'r'
    constant CH_S     : char_t := "01111";   -- looks like 5
    constant CH_L     : char_t := "10000";
    constant CH_H     : char_t := "10001";
    constant CH_DASH  : char_t := "10010";   -- '-' = digit slot still empty
    constant CH_BLANK : char_t := "10011";

    -- Index 0 = LEFTMOST display position (AN7), index 7 = RIGHTMOST (AN0)
    type char_array is array (0 to 7) of char_t;

    -- Segment lines for the Nexys A7: SEG(0)=CA(a) ... SEG(6)=CG(g), ACTIVE LOW
    function char_to_seg(c : char_t) return std_logic_vector;

    -- Builds the default password 1-2-3-4-5-6-7-8 (first digit = most significant nibble)
    function make_default_password(n : integer) return std_logic_vector;

end package Door_Lock_Pkg;


package body Door_Lock_Pkg is

    function char_to_seg(c : char_t) return std_logic_vector is
        variable s : std_logic_vector(6 downto 0);   -- order: g f e d c b a, 1 = lit
    begin
        case to_integer(unsigned(c)) is
            when 0  => s := "0111111";
            when 1  => s := "0000110";
            when 2  => s := "1011011";
            when 3  => s := "1001111";
            when 4  => s := "1100110";
            when 5  => s := "1101101";
            when 6  => s := "1111101";
            when 7  => s := "0000111";
            when 8  => s := "1111111";
            when 9  => s := "1101111";
            when 10 => s := "1111100";   -- b
            when 11 => s := "1111001";   -- E
            when 12 => s := "1010100";   -- n
            when 13 => s := "1110111";   -- A
            when 14 => s := "1010000";   -- r
            when 15 => s := "1101101";   -- S
            when 16 => s := "0111000";   -- L
            when 17 => s := "1110110";   -- H
            when 18 => s := "1000000";   -- -
            when others => s := "0000000";   -- blank
        end case;
        return not s;                     -- Nexys A7 segments are active low
    end function;

    function make_default_password(n : integer) return std_logic_vector is
        variable r : std_logic_vector(4*n-1 downto 0);
    begin
        for i in 0 to n-1 loop                -- i = 0 is the FIRST digit typed
            r(4*(n-i)-1 downto 4*(n-i)-4) := std_logic_vector(to_unsigned((i+1) mod 10, 4));
        end loop;
        return r;
    end function;

end package body Door_Lock_Pkg;
