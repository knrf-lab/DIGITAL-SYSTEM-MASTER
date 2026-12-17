library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.Door_Lock_Pkg.all;

-- Door lock controller (Moore FSM + datapath), extended version.
-- Built on the 65-point baseline; everything marked [NEW] was added.
--
-- States:
--   LOCKED    : door locked, no digits entered yet
--   ENTERING  : some digits entered (digit counter = 1 .. N_DIGITS-1)
--   READY     : all N_DIGITS entered, waiting for submit (BTNC)
--   UNLOCKED  : correct password / override, door open
--   DENIED    : wrong password (until next BTNC or BTND)
--   CHANGE_PW : [NEW] user is typing a NEW password (reachable only from UNLOCKED)
--
-- Transitions added on top of the baseline:
--   [NEW] BTNR (override)  : LOCKED / ENTERING / READY / DENIED -> UNLOCKED
--                            (simulates the inside handle, password not needed)
--   [NEW] BTNL (change)    : UNLOCKED -> CHANGE_PW
--   [NEW] CHANGE_PW        : same switch + BTNC entry; the LAST digit stores the new
--                            password and returns to UNLOCKED. BTND cancels (old password kept).
--   [NEW] autolock_timeout : UNLOCKED -> LOCKED (pulse from Auto_Lock_Timer)
--
-- Inputs btn_* and autolock_timeout must be 1-clock pulses.

entity Lock_FSM is
    Generic (
        N_DIGITS : integer := 8                          -- [CHANGED] 4 -> 8 digits (max 8 for the display)
    );
    Port (
        clk, rst         : in std_logic;
        btn_confirm      : in std_logic;                 -- BTNC: store digit / submit
        btn_lock         : in std_logic;                 -- BTNU: re-lock the door
        btn_clear        : in std_logic;                 -- BTND: clear entry / cancel change
        btn_change       : in std_logic;                 -- [NEW] BTNL: start change password
        btn_override     : in std_logic;                 -- [NEW] BTNR: open from inside
        autolock_timeout : in std_logic;                 -- [NEW] from Auto_Lock_Timer
        digit_in         : in std_logic_vector(3 downto 0);
        led_locked       : out std_logic;
        led_unlocked     : out std_logic;
        led_wrong        : out std_logic;
        led_change       : out std_logic;                -- [NEW] lit while CHANGE_PW
        led_progress     : out std_logic_vector(N_DIGITS-1 downto 0);
        -- [NEW] internal values exported for the display / buzzer blocks
        state_out        : out lock_state_t;
        entered_out      : out std_logic_vector(4*N_DIGITS-1 downto 0);
        count_out        : out integer range 0 to N_DIGITS
    );
end Lock_FSM;

architecture Behavioral of Lock_FSM is

signal state : lock_state_t := LOCKED;

-- [CHANGED] default password is generated for any N_DIGITS (1-2-3-4-5-6-7-8 for 8 digits)
constant DEFAULT_PASSWORD : std_logic_vector(4*N_DIGITS-1 downto 0) := make_default_password(N_DIGITS);

signal password    : std_logic_vector(4*N_DIGITS-1 downto 0) := DEFAULT_PASSWORD; -- stored password register
signal entered     : std_logic_vector(4*N_DIGITS-1 downto 0) := (others => '0');  -- digits typed by user
signal count       : integer range 0 to N_DIGITS := 0;                            -- digits entered so far
signal digit_valid : std_logic;

begin
    -- BCD validity check: digit is INVALID (10..15) when D3 = 1 and (D2 = 1 or D1 = 1)
    digit_valid <= not (digit_in(3) and (digit_in(2) or digit_in(1)));

    process(rst, clk)
    begin
        if (rst = '1') then
            state    <= LOCKED;
            entered  <= (others => '0');
            count    <= 0;
            password <= DEFAULT_PASSWORD;                -- password is volatile: reset restores default
        elsif rising_edge(clk) then
            case state is

                when LOCKED | ENTERING =>
                    if (btn_override = '1') then                         -- [NEW] open from inside
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= UNLOCKED;
                    elsif (btn_clear = '1') then
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= LOCKED;
                    elsif (btn_confirm = '1' and digit_valid = '1') then
                        entered <= entered(4*N_DIGITS-5 downto 0) & digit_in;   -- shift new digit in from the right
                        count   <= count + 1;
                        if (count = N_DIGITS - 1) then
                            state <= READY;              -- that was the last digit
                        else
                            state <= ENTERING;
                        end if;
                    end if;                              -- invalid digit: ignored

                when READY =>
                    if (btn_override = '1') then                         -- [NEW]
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= UNLOCKED;
                    elsif (btn_clear = '1') then
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= LOCKED;
                    elsif (btn_confirm = '1') then
                        if (entered = password) then     -- comparator
                            state <= UNLOCKED;
                        else
                            state <= DENIED;
                        end if;
                        entered <= (others => '0');
                        count   <= 0;
                    end if;

                when DENIED =>
                    if (btn_override = '1') then                         -- [NEW]
                        state <= UNLOCKED;
                    elsif (btn_confirm = '1' or btn_clear = '1') then
                        state <= LOCKED;                 -- this press is NOT counted as a digit
                    end if;

                when UNLOCKED =>
                    if (btn_lock = '1' or autolock_timeout = '1') then   -- [NEW] timeout also locks
                        state <= LOCKED;
                    elsif (btn_change = '1') then                        -- [NEW] start changing the password
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= CHANGE_PW;
                    end if;

                when CHANGE_PW =>                                        -- [NEW] whole state
                    if (btn_clear = '1') then                            -- cancel: old password stays
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= UNLOCKED;
                    elsif (btn_confirm = '1' and digit_valid = '1') then
                        if (count = N_DIGITS - 1) then
                            -- last digit: new password = the digits typed so far + this digit
                            password <= entered(4*N_DIGITS-5 downto 0) & digit_in;
                            entered  <= (others => '0');
                            count    <= 0;
                            state    <= UNLOCKED;
                        else
                            entered <= entered(4*N_DIGITS-5 downto 0) & digit_in;
                            count   <= count + 1;
                        end if;
                    end if;

            end case;
        end if;
    end process;

    -- Moore outputs (depend only on state and digit counter)
    -- The door is open in both UNLOCKED and CHANGE_PW.
    led_locked   <= '0' when (state = UNLOCKED or state = CHANGE_PW) else '1';
    led_unlocked <= '1' when (state = UNLOCKED or state = CHANGE_PW) else '0';
    led_wrong    <= '1' when state = DENIED    else '0';
    led_change   <= '1' when state = CHANGE_PW else '0';

    -- Progress LEDs: LED i is on when more than i digits have been entered
    PROGRESS: for i in 0 to N_DIGITS-1 generate
        led_progress(i) <= '1' when count > i else '0';
    end generate;

    state_out   <= state;
    entered_out <= entered;
    count_out   <= count;

end Behavioral;
