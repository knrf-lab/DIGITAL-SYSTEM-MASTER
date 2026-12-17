library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.Door_Lock_Pkg.all;

-- Decides WHAT the 8-digit 7-segment display shows (purely combinational).
-- Seg7_Driver then only has to scan whatever this block produces.
--
--   LOCKED / ENTERING / READY : typed digits, calculator style (new digit appears on the
--                               right and pushes older ones left), '-' for empty slots.
--                               Example after typing 1,2,3 :  - - - - - 1 2 3
--   UNLOCKED                  : "BENAR"   (correct)
--   DENIED                    : "SALAH"   (wrong)
--   CHANGE_PW                 : typed digits like above, with ALL decimal points on
--
-- Why right-aligned: Lock_FSM's 'entered' register is a shift register, so nibble 0
-- is always the newest digit. Nibble j maps straight to display position 7-j
-- and no index arithmetic is needed.

entity Display_Ctrl is
    Generic (
        N_DIGITS : integer := 8                           -- must be <= 8 (8 display positions)
    );
    Port (
        state   : in lock_state_t;
        entered : in std_logic_vector(4*N_DIGITS-1 downto 0);
        count   : in integer range 0 to N_DIGITS;
        chars   : out char_array;                         -- index 0 = leftmost position
        dots    : out std_logic_vector(0 to 7)            -- '1' = decimal point on
    );
end Display_Ctrl;

architecture Behavioral of Display_Ctrl is
begin
    process(state, entered, count)
    begin
        chars <= (others => CH_BLANK);
        dots  <= (others => '0');

        case state is
            when UNLOCKED =>
                chars(0) <= CH_B;  chars(1) <= CH_E;  chars(2) <= CH_N;
                chars(3) <= CH_A;  chars(4) <= CH_R;

            when DENIED =>
                chars(0) <= CH_S;  chars(1) <= CH_A;  chars(2) <= CH_L;
                chars(3) <= CH_A;  chars(4) <= CH_H;

            when others =>                                -- LOCKED, ENTERING, READY, CHANGE_PW
                for j in 0 to N_DIGITS-1 loop
                    if (j < count) then
                        chars(7 - j) <= '0' & entered(4*j+3 downto 4*j);   -- the digit itself
                    else
                        chars(7 - j) <= CH_DASH;                           -- not typed yet
                    end if;
                end loop;
                if (state = CHANGE_PW) then
                    dots <= (others => '1');              -- decimal points = "new password" mode
                end if;
        end case;
    end process;
end Behavioral;
