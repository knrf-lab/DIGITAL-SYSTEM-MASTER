library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Self-checking testbench for Door_Lock_Top (streamlined: Buttons, Lock_FSM, Display, Buzzer).
-- Run with "run all". The console prints PASS/FAIL for every check and
-- "ALL TESTS PASSED" at the end. Total simulation time is about 170 us.
--
-- To keep the simulation short the generics are scaled down:
--   DEBOUNCE_COUNT = 4 clocks, AUTOLOCK_CYCLES = 5000 clocks (= 50 us instead of 5 s),
--   REFRESH_BITS = 3 (display scans fast), buzzer tones/lengths shortened.
--
-- Default password is 1-2-3-4-5-6-7-8.
-- LED(15)=LOCKED LED(14)=UNLOCKED LED(13)=WRONG LED(12)=CHANGE LED(7:0)=progress

entity tb_Door_Lock_Full is
end tb_Door_Lock_Full;

architecture Behavioral of tb_Door_Lock_Full is

-- Expected display patterns, used only by the checks below.
-- A character code: 0..9 = digits, then letters, dash and blank.
subtype char_t is std_logic_vector(4 downto 0);
constant CH_B     : char_t := "01010";
constant CH_E     : char_t := "01011";
constant CH_N     : char_t := "01100";
constant CH_A     : char_t := "01101";
constant CH_R     : char_t := "01110";
constant CH_S     : char_t := "01111";
constant CH_L     : char_t := "10000";
constant CH_H     : char_t := "10001";
constant CH_DASH  : char_t := "10010";
constant CH_BLANK : char_t := "10011";

-- What SEG should read (active low, g f e d c b a) for each character code
function char_to_seg(c : char_t) return std_logic_vector is
    variable s : std_logic_vector(6 downto 0);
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
        when others => s := "0000000";
    end case;
    return not s;
end function;

signal CLK100MHZ  : std_logic := '0';
signal CPU_RESETN : std_logic := '0';
signal BTNC, BTNU, BTND, BTNL, BTNR : std_logic := '0';
signal SW         : std_logic_vector(3 downto 0) := "0000";
signal LED        : std_logic_vector(15 downto 0);
signal AN         : std_logic_vector(7 downto 0);
signal SEG        : std_logic_vector(6 downto 0);
signal DP         : std_logic;
signal BUZZER     : std_logic;
signal sim_done   : boolean := false;

begin
    UUT: entity work.Door_Lock_Top
        generic map (DEBOUNCE_COUNT => 4, AUTOLOCK_CYCLES => 5000, REFRESH_BITS => 3,
                     HALF_OK => 10, HALF_FAIL => 25, LEN_OK => 400, LEN_FAIL => 800)
        port map (CLK100MHZ => CLK100MHZ, CPU_RESETN => CPU_RESETN,
                  BTNC => BTNC, BTNU => BTNU, BTND => BTND, BTNL => BTNL, BTNR => BTNR,
                  SW => SW, LED => LED, AN => AN, SEG => SEG, DP => DP, BUZZER => BUZZER);

    -- 100 MHz clock (10 ns period), stops when the test is finished
    CLK100MHZ <= not CLK100MHZ after 5 ns when not sim_done else '0';

    STIMULUS: process
        variable errors : integer := 0;
        variable t_start, t_end : time;

        procedure press(signal btn : out std_logic) is
        begin
            btn <= '1';  wait for 200 ns;
            btn <= '0';  wait for 200 ns;
        end procedure;

        procedure enter_digit(d : in std_logic_vector(3 downto 0)) is
        begin
            SW <= d;  wait for 50 ns;
            press(BTNC);
        end procedure;

        -- Type 8 digits: v(31 downto 28) is the FIRST digit, v(3 downto 0) the last
        procedure enter_number(v : in std_logic_vector(31 downto 0)) is
        begin
            for i in 7 downto 0 loop
                enter_digit(v(4*i+3 downto 4*i));
            end loop;
        end procedure;

        procedure check(cond : in boolean; msg : in string) is
        begin
            if cond then
                report "PASS: " & msg severity note;
            else
                report "FAIL: " & msg severity error;
                errors := errors + 1;
            end if;
        end procedure;

        -- Wait for display position p (0 = leftmost) to be scanned, then compare its segments
        procedure check_char(p : in integer; code : in char_t; msg : in string) is
        begin
            wait until AN(7 - p) = '0' for 5 us;
            wait for 1 ns;
            check(AN(7 - p) = '0' and SEG = char_to_seg(code), msg);
        end procedure;

        -- Measure the buzzer half period (time HIGH) and compare with the expected value
        procedure check_tone(expected : in time; msg : in string) is
            variable t1, t2 : time;
        begin
            wait until BUZZER = '1' for 3 us;
            check(BUZZER = '1', msg & ": tone present");
            if BUZZER = '1' then
                t1 := now;
                wait until BUZZER = '0' for 3 us;
                t2 := now;
                check((t2 - t1) = expected, msg & ": half period = " & time'image(expected));
            end if;
        end procedure;

    begin
        -- Reset
        CPU_RESETN <= '0';  wait for 100 ns;
        CPU_RESETN <= '1';  wait for 100 ns;
        check(LED(15) = '1' and LED(14) = '0' and LED(13) = '0' and LED(12) = '0', "after reset: LOCKED");
        check(BUZZER = '0', "after reset: buzzer silent");
        check_char(0, CH_DASH, "display: 8 empty slots (leftmost '-')");
        check_char(7, CH_DASH, "display: 8 empty slots (rightmost '-')");

        -- Test 1: 8-digit correct password, progress LEDs and live digit display
        enter_digit("0001");
        check(LED(7 downto 0) = "00000001", "T1 progress 1 digit");
        enter_digit("0010");
        enter_digit("0011");
        check(LED(7 downto 0) = "00000111", "T1 progress 3 digits");
        check_char(7, "00011", "T1 display rightmost = 3 (newest digit)");
        check_char(6, "00010", "T1 display next = 2");
        check_char(5, "00001", "T1 display next = 1");
        check_char(4, CH_DASH, "T1 display empty slot still '-'");
        enter_digit("0100");
        enter_digit("0101");
        enter_digit("0110");
        enter_digit("0111");
        enter_digit("1000");
        check(LED(7 downto 0) = "11111111", "T1 progress 8 digits");
        check(LED(15) = '1', "T1 still LOCKED before submit");
        check_char(0, "00001", "T1 display leftmost = first digit 1");
        press(BTNC);
        check(LED(14) = '1' and LED(15) = '0', "T1 correct password -> UNLOCKED");
        check_char(0, CH_B, "T1 display 'b'");
        check_char(1, CH_E, "T1 display 'E'");
        check_char(2, CH_N, "T1 display 'n'");
        check_char(3, CH_A, "T1 display 'A'");
        check_char(4, CH_R, "T1 display 'r'  -> BENAR");
        check_char(5, CH_BLANK, "T1 display blank after BENAR");
        check_tone(100 ns, "T1 'correct' beep (high tone)");

        -- Test 2: input blocked while UNLOCKED, BTNU re-locks
        enter_digit("0101");
        check(LED(14) = '1' and LED(7 downto 0) = "00000000", "T2 BTNC ignored while UNLOCKED");
        press(BTNU);
        check(LED(15) = '1' and LED(14) = '0', "T2 BTNU -> LOCKED");
        wait for 5 us;
        check(BUZZER = '0', "T2 buzzer back to silent after the beep");

        -- Test 3: wrong password -> DENIED, "SALAH", low "wrong" tone
        enter_number(x"12345687");
        press(BTNC);
        check(LED(13) = '1' and LED(15) = '1' and LED(14) = '0', "T3 wrong password -> DENIED");
        check_char(0, CH_S, "T3 display 'S'");
        check_char(1, CH_A, "T3 display 'A'");
        check_char(2, CH_L, "T3 display 'L'");
        check_char(3, CH_A, "T3 display 'A'");
        check_char(4, CH_H, "T3 display 'H'  -> SALAH");
        check_tone(250 ns, "T3 'wrong' beep (low tone)");
        press(BTNC);
        check(LED(13) = '0' and LED(15) = '1' and LED(7 downto 0) = "00000000", "T3 BTNC -> LOCKED, not counted as a digit");
        wait for 5 us;

        -- Test 4: invalid BCD digits are ignored
        enter_digit("1010");
        enter_digit("1111");
        check(LED(7 downto 0) = "00000000", "T4 invalid digits ignored");

        -- Test 5: BTND clears a half-typed entry
        enter_digit("1001");
        enter_digit("1001");
        check(LED(7 downto 0) = "00000011", "T5 two digits entered");
        press(BTND);
        check(LED(7 downto 0) = "00000000" and LED(15) = '1', "T5 BTND clears entry");

        -- Test 6: override (inside handle) from LOCKED, ENTERING and DENIED
        press(BTNR);
        check(LED(14) = '1' and LED(15) = '0', "T6 BTNR from LOCKED -> UNLOCKED");
        press(BTNU);
        enter_digit("0001");
        enter_digit("0010");
        press(BTNR);
        check(LED(14) = '1' and LED(7 downto 0) = "00000000", "T6 BTNR from ENTERING -> UNLOCKED, entry cleared");
        press(BTNU);
        enter_number(x"00000000");
        press(BTNC);
        check(LED(13) = '1', "T6 setup: DENIED");
        press(BTNR);
        check(LED(14) = '1' and LED(13) = '0', "T6 BTNR from DENIED -> UNLOCKED");

        -- Test 7: change password (from UNLOCKED), 8 digits, old password stops working
        press(BTNL);
        check(LED(12) = '1' and LED(14) = '1', "T7 BTNL -> CHANGE_PW mode (LED12 on, door still open)");
        enter_digit("1000");
        check(LED(7 downto 0) = "00000001", "T7 progress in change mode");
        wait until AN(0) = '0' for 5 us;  wait for 1 ns;
        check(DP = '0', "T7 decimal points lit in change mode");
        -- finish typing 8-7-6-5-4-3-2-1 (the 8 was typed above); the 8th digit stores the new password
        enter_digit("0111");
        enter_digit("0110");
        enter_digit("0101");
        enter_digit("0100");
        enter_digit("0011");
        enter_digit("0010");
        check(LED(12) = '1', "T7 still in change mode after 7 digits");
        enter_digit("0001");
        check(LED(12) = '0' and LED(14) = '1', "T7 new password stored -> back to UNLOCKED");
        press(BTNU);
        enter_number(x"12345678");
        press(BTNC);
        check(LED(13) = '1', "T7 OLD password now rejected");
        press(BTNC);
        enter_number(x"87654321");
        press(BTNC);
        check(LED(14) = '1', "T7 NEW password accepted -> UNLOCKED");

        -- Test 8: cancel change with BTND keeps the current password
        press(BTNL);
        enter_digit("0001");
        enter_digit("0010");
        press(BTND);
        check(LED(12) = '0' and LED(14) = '1' and LED(7 downto 0) = "00000000", "T8 BTND cancels change, back to UNLOCKED");
        press(BTNU);
        enter_number(x"87654321");
        press(BTNC);
        check(LED(14) = '1', "T8 password unchanged after cancel");

        -- Test 9: auto-lock after AUTOLOCK_CYCLES (5000 clocks = 50 us here, 5 s on the board)
        press(BTNU);
        press(BTNR);
        t_start := now;
        check(LED(14) = '1', "T9 UNLOCKED, timer started");
        wait for 20 us;
        check(LED(14) = '1' and LED(15) = '0', "T9 still unlocked after 20 us");
        wait until LED(15) = '1' for 60 us;
        t_end := now;
        check(LED(15) = '1' and LED(14) = '0', "T9 auto-lock -> LOCKED (LED15 back on)");
        check((t_end - t_start) > 45 us and (t_end - t_start) < 56 us, "T9 locked after about 50 us");

        -- Test 10: timer restarts for each unlock (not cumulative)
        press(BTNR);
        wait for 30 us;
        press(BTNU);
        press(BTNR);
        wait for 30 us;
        check(LED(14) = '1', "T10 timer restarted on the 2nd unlock (still open after another 30 us)");
        press(BTNU);

        -- Summary
        if errors = 0 then
            report "ALL TESTS PASSED" severity note;
        else
            report "TESTS FAILED: " & integer'image(errors) & " error(s)" severity error;
        end if;
        sim_done <= true;
        wait;
    end process;

end Behavioral;
