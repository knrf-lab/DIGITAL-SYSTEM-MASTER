library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Door_Lock_Top: connects the Nexys A7-100T board to the 4 blocks.
--
--   Buttons  -> Lock_FSM -> Display   (7-segment)
--                        -> Buzzer    (piezo on Pmod JA1)
--                        -> LEDs      (decoded right here)
--
-- Board connections:
--   SW[3:0]    : BCD digit                LED[7:0]  : digit progress
--   BTNC       : confirm digit / submit   LED[12]   : CHANGE PASSWORD mode
--   BTNU       : lock                     LED[13]   : WRONG
--   BTND       : clear entry / cancel     LED[14]   : UNLOCKED (door open)
--   BTNL       : change password          LED[15]   : LOCKED
--   BTNR       : override (inside)        AN/SEG/DP : 7-segment display
--   CPU_RESETN : reset (active low)       BUZZER    : Pmod JA pin 1

entity Door_Lock_Top is
    Generic (
        DEBOUNCE_COUNT  : integer := 1000000;     -- 10 ms button sampling
        AUTOLOCK_CYCLES : integer := 500000000;   -- 5 s auto-lock (requirement: more than 3 s)
        REFRESH_BITS    : integer := 17;          -- 7-segment scan speed
        HALF_OK         : integer := 25000;       -- buzzer 2 kHz
        HALF_FAIL       : integer := 125000;      -- buzzer 400 Hz
        LEN_OK          : integer := 30000000;    -- buzzer 0.3 s
        LEN_FAIL        : integer := 60000000     -- buzzer 0.6 s
    );
    Port (
        CLK100MHZ  : in std_logic;
        CPU_RESETN : in std_logic;
        BTNC, BTNU, BTND, BTNL, BTNR : in std_logic;
        SW         : in std_logic_vector(3 downto 0);
        LED        : out std_logic_vector(15 downto 0);
        AN         : out std_logic_vector(7 downto 0);
        SEG        : out std_logic_vector(6 downto 0);
        DP         : out std_logic;
        BUZZER     : out std_logic
    );
end Door_Lock_Top;

architecture Behavioral of Door_Lock_Top is

signal rst      : std_logic;
signal btn_raw  : std_logic_vector(4 downto 0);      -- the 5 buttons as one vector
signal pulse    : std_logic_vector(4 downto 0);      -- 1-clock press pulses (same bit order)
signal is_open, is_wrong, is_change : std_logic;     -- FSM status
signal entered  : std_logic_vector(31 downto 0);
signal count    : integer range 0 to 8;

begin
    rst <= not CPU_RESETN;                           -- the CPU_RESET button is active low

    -- Bit order: 4 = BTNC, 3 = BTNU, 2 = BTND, 1 = BTNL, 0 = BTNR
    btn_raw <= BTNC & BTNU & BTND & BTNL & BTNR;

    BTN: entity work.Buttons
        generic map (DEBOUNCE_COUNT => DEBOUNCE_COUNT)
        port map (clk => CLK100MHZ, rst => rst, btn_in => btn_raw, pulse => pulse);

    FSM: entity work.Lock_FSM
        generic map (AUTOLOCK_CYCLES => AUTOLOCK_CYCLES)
        port map (
            clk          => CLK100MHZ,
            rst          => rst,
            btn_confirm  => pulse(4),
            btn_lock     => pulse(3),
            btn_clear    => pulse(2),
            btn_change   => pulse(1),
            btn_override => pulse(0),
            digit_in     => SW,
            is_open      => is_open,
            is_wrong     => is_wrong,
            is_change    => is_change,
            progress     => LED(7 downto 0),
            entered_out  => entered,
            count_out    => count
        );

    DSP: entity work.Display
        generic map (REFRESH_BITS => REFRESH_BITS)
        port map (clk => CLK100MHZ, rst => rst, is_open => is_open, is_wrong => is_wrong,
                  is_change => is_change, entered => entered, count => count,
                  AN => AN, SEG => SEG, DP => DP);

    BZ: entity work.Buzzer
        generic map (HALF_OK => HALF_OK, HALF_FAIL => HALF_FAIL, LEN_OK => LEN_OK, LEN_FAIL => LEN_FAIL)
        port map (clk => CLK100MHZ, rst => rst, is_open => is_open, is_wrong => is_wrong, tone => BUZZER);

    -- Status LEDs (the door counts as open in UNLOCKED and while changing the password)
    LED(15) <= not (is_open or is_change);           -- LOCKED
    LED(14) <= is_open or is_change;                 -- UNLOCKED
    LED(13) <= is_wrong;                             -- WRONG
    LED(12) <= is_change;                            -- CHANGE PASSWORD
    LED(11 downto 8) <= (others => '0');             -- unused

end Behavioral;
