library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Lock_FSM: the door lock controller. Moore FSM + datapath + auto-lock timer.
--
-- States:
--   LOCKED    : door locked, nothing typed yet
--   ENTERING  : 1 to 7 digits typed
--   READY     : all 8 digits typed, waiting for submit (BTNC)
--   UNLOCKED  : correct password or override; auto-lock timer running
--   DENIED    : wrong password (until BTNC or BTND)
--   CHANGE_PW : typing a new password (only reachable from UNLOCKED)
--
-- Datapath (registers next to the FSM):
--   entered  : 32-bit shift register, the 8 digits typed so far (4 bits each)
--   count    : how many digits are in 'entered' (0 to 8)
--   password : 32-bit stored password, default 1-2-3-4-5-6-7-8
--   timer    : auto-lock counter, counts only in UNLOCKED
--
-- All btn_* inputs are 1-clock pulses from the Buttons block.

entity Lock_FSM is
    Generic (
        AUTOLOCK_CYCLES : integer := 500000000       -- 500,000,000 x 10 ns = 5 s (testbench uses 5000)
    );
    Port (
        clk, rst     : in std_logic;
        btn_confirm  : in std_logic;                     -- BTNC: store digit / submit
        btn_lock     : in std_logic;                     -- BTNU: lock the door
        btn_clear    : in std_logic;                     -- BTND: clear entry / cancel change
        btn_change   : in std_logic;                     -- BTNL: start changing the password
        btn_override : in std_logic;                     -- BTNR: open from inside
        digit_in     : in std_logic_vector(3 downto 0);  -- SW[3:0], one BCD digit
        -- Moore outputs (depend only on the state and the digit count)
        is_open      : out std_logic;                    -- '1' in UNLOCKED
        is_wrong     : out std_logic;                    -- '1' in DENIED
        is_change    : out std_logic;                    -- '1' in CHANGE_PW
        progress     : out std_logic_vector(7 downto 0); -- progress LEDs, one per digit typed
        entered_out  : out std_logic_vector(31 downto 0);-- typed digits, for the display
        count_out    : out integer range 0 to 8          -- number of digits typed, for the display
    );
end Lock_FSM;

architecture Behavioral of Lock_FSM is

type state_type is (LOCKED, ENTERING, READY, UNLOCKED, DENIED, CHANGE_PW);
signal state : state_type := LOCKED;

constant DEFAULT_PASSWORD : std_logic_vector(31 downto 0) := x"12345678";

signal password    : std_logic_vector(31 downto 0) := DEFAULT_PASSWORD;
signal entered     : std_logic_vector(31 downto 0) := (others => '0');
signal count       : integer range 0 to 8 := 0;
signal timer       : integer range 0 to AUTOLOCK_CYCLES - 1 := 0;
signal digit_valid : std_logic;

begin
    -- BCD check: a 4-bit value is above 9 when D3 = 1 and (D2 = 1 or D1 = 1)
    digit_valid <= not (digit_in(3) and (digit_in(2) or digit_in(1)));

    process(rst, clk)
    begin
        if (rst = '1') then
            state    <= LOCKED;
            entered  <= (others => '0');
            count    <= 0;
            password <= DEFAULT_PASSWORD;            -- reset restores the default password
            timer    <= 0;
        elsif rising_edge(clk) then
            timer <= 0;                              -- timer is cleared in every state except UNLOCKED

            case state is

                when LOCKED | ENTERING =>
                    if (btn_override = '1') then                 -- open from inside
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= UNLOCKED;
                    elsif (btn_clear = '1') then                 -- clear what was typed
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= LOCKED;
                    elsif (btn_confirm = '1' and digit_valid = '1') then
                        entered <= entered(27 downto 0) & digit_in;   -- shift the new digit in from the right
                        count   <= count + 1;
                        if (count = 7) then
                            state <= READY;                      -- that was the 8th digit
                        else
                            state <= ENTERING;
                        end if;
                    end if;                                      -- invalid digit: ignored

                when READY =>
                    if (btn_override = '1') then
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= UNLOCKED;
                    elsif (btn_clear = '1') then
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= LOCKED;
                    elsif (btn_confirm = '1') then               -- submit: compare all 32 bits at once
                        if (entered = password) then
                            state <= UNLOCKED;
                        else
                            state <= DENIED;
                        end if;
                        entered <= (others => '0');
                        count   <= 0;
                    end if;

                when DENIED =>
                    if (btn_override = '1') then
                        state <= UNLOCKED;
                    elsif (btn_confirm = '1' or btn_clear = '1') then
                        state <= LOCKED;                         -- this press is not counted as a digit
                    end if;

                when UNLOCKED =>
                    if (btn_lock = '1' or timer = AUTOLOCK_CYCLES - 1) then
                        state <= LOCKED;                         -- lock button, or 5 s have passed
                    elsif (btn_change = '1') then
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= CHANGE_PW;
                    else
                        timer <= timer + 1;                      -- auto-lock timer counts up
                    end if;

                when CHANGE_PW =>
                    if (btn_clear = '1') then                    -- cancel: the old password stays
                        entered <= (others => '0');
                        count   <= 0;
                        state   <= UNLOCKED;
                    elsif (btn_confirm = '1' and digit_valid = '1') then
                        if (count = 7) then                      -- 8th digit: save the new password
                            password <= entered(27 downto 0) & digit_in;
                            entered  <= (others => '0');
                            count    <= 0;
                            state    <= UNLOCKED;
                        else
                            entered <= entered(27 downto 0) & digit_in;
                            count   <= count + 1;
                        end if;
                    end if;

            end case;
        end if;
    end process;

    -- Moore outputs
    is_open   <= '1' when state = UNLOCKED  else '0';
    is_wrong  <= '1' when state = DENIED    else '0';
    is_change <= '1' when state = CHANGE_PW else '0';

    -- Progress LED i is on when more than i digits have been typed
    PROGRESS_LEDS: for i in 0 to 7 generate
        progress(i) <= '1' when count > i else '0';
    end generate;

    entered_out <= entered;
    count_out   <= count;

end Behavioral;
