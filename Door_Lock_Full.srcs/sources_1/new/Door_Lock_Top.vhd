library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.Door_Lock_Pkg.all;

-- Top level: connects the Nexys A7-100T pins to all blocks.
--
--   SW[3:0]    : BCD digit input          LED[7:0]  : digit progress (8 digits)
--   BTNC       : confirm digit / submit   LED[12]   : CHANGE PASSWORD mode
--   BTNU       : lock                     LED[13]   : WRONG
--   BTND       : clear entry / cancel     LED[14]   : UNLOCKED
--   BTNL       : change password          LED[15]   : LOCKED
--   BTNR       : override (inside handle) AN/SEG/DP : 8-digit 7-segment display
--   CPU_RESETN : global reset (active-low) BUZZER   : Pmod JA pin 1 (passive piezo)
--
-- Block structure (matches the planned block diagram):
--   5 x Debouncer -> Lock_FSM -> Display_Ctrl -> Seg7_Driver
--                       |-> Buzzer_Ctrl
--                       |<->Auto_Lock_Timer

entity Door_Lock_Top is
    Generic (
        N_DIGITS       : integer := 8;
        DEBOUNCE_COUNT : integer := 1000000;              -- 10 ms; testbench sets this small
        AUTOLOCK_CYCLES: integer := 500000000;            -- 5 s at 100 MHz (must be > 3 s)
        REFRESH_BITS   : integer := 17;                   -- 7-segment scan speed
        HALF_OK        : integer := 25000;                -- buzzer: 2 kHz
        HALF_FAIL      : integer := 125000;               -- buzzer: 400 Hz
        LEN_OK         : integer := 30000000;             -- buzzer: 0.3 s
        LEN_FAIL       : integer := 60000000              -- buzzer: 0.6 s
    );
    Port (
        CLK100MHZ  : in std_logic;
        CPU_RESETN : in std_logic;
        BTNC       : in std_logic;
        BTNU       : in std_logic;
        BTND       : in std_logic;
        BTNL       : in std_logic;
        BTNR       : in std_logic;
        SW         : in std_logic_vector(3 downto 0);
        LED        : out std_logic_vector(15 downto 0);
        AN         : out std_logic_vector(7 downto 0);
        SEG        : out std_logic_vector(6 downto 0);
        DP         : out std_logic;
        BUZZER     : out std_logic
    );
end Door_Lock_Top;

architecture Behavioral of Door_Lock_Top is

signal rst : std_logic;
signal confirm_p, lock_p, clear_p, change_p, override_p : std_logic;   -- 1-clock button pulses
signal timeout_p   : std_logic;                                         -- auto-lock timeout pulse
signal timer_en    : std_logic;

signal state       : lock_state_t;
signal entered     : std_logic_vector(4*N_DIGITS-1 downto 0);
signal count       : integer range 0 to N_DIGITS;
signal chars       : char_array;
signal dots        : std_logic_vector(0 to 7);
signal progress    : std_logic_vector(N_DIGITS-1 downto 0);

begin
    rst <= not CPU_RESETN;                               -- CPU_RESET button is active-low

    -- One debouncer per button (direct entity instantiation, no component declarations needed)
    DB_C: entity work.Debouncer generic map (DEBOUNCE_COUNT => DEBOUNCE_COUNT)
                                port map (clk => CLK100MHZ, rst => rst, btn_in => BTNC, pulse => confirm_p);
    DB_U: entity work.Debouncer generic map (DEBOUNCE_COUNT => DEBOUNCE_COUNT)
                                port map (clk => CLK100MHZ, rst => rst, btn_in => BTNU, pulse => lock_p);
    DB_D: entity work.Debouncer generic map (DEBOUNCE_COUNT => DEBOUNCE_COUNT)
                                port map (clk => CLK100MHZ, rst => rst, btn_in => BTND, pulse => clear_p);
    DB_L: entity work.Debouncer generic map (DEBOUNCE_COUNT => DEBOUNCE_COUNT)
                                port map (clk => CLK100MHZ, rst => rst, btn_in => BTNL, pulse => change_p);
    DB_R: entity work.Debouncer generic map (DEBOUNCE_COUNT => DEBOUNCE_COUNT)
                                port map (clk => CLK100MHZ, rst => rst, btn_in => BTNR, pulse => override_p);

    -- Door lock controller
    FSM: entity work.Lock_FSM generic map (N_DIGITS => N_DIGITS)
                  port map (
                      clk              => CLK100MHZ,
                      rst              => rst,
                      btn_confirm      => confirm_p,
                      btn_lock         => lock_p,
                      btn_clear        => clear_p,
                      btn_change       => change_p,
                      btn_override     => override_p,
                      autolock_timeout => timeout_p,
                      digit_in         => SW,
                      led_locked       => LED(15),
                      led_unlocked     => LED(14),
                      led_wrong        => LED(13),
                      led_change       => LED(12),
                      led_progress     => progress,
                      state_out        => state,
                      entered_out      => entered,
                      count_out        => count
                  );

    LED(N_DIGITS-1 downto 0) <= progress;                -- progress LEDs
    LED(11 downto N_DIGITS)  <= (others => '0');         -- unused LEDs off

    -- Auto-lock: the timer only runs while the door is UNLOCKED
    -- (it is cleared in CHANGE_PW, so changing the password restarts the full time afterwards)
    timer_en <= '1' when state = UNLOCKED else '0';
    TMR: entity work.Auto_Lock_Timer generic map (CLOCKS_TO_LOCK => AUTOLOCK_CYCLES)
                                     port map (clk => CLK100MHZ, rst => rst, enable => timer_en, timeout => timeout_p);

    -- 7-segment display: Display_Ctrl decides the content, Seg7_Driver scans it
    DSP: entity work.Display_Ctrl generic map (N_DIGITS => N_DIGITS)
                                  port map (state => state, entered => entered, count => count,
                                            chars => chars, dots => dots);
    SEG7: entity work.Seg7_Driver generic map (REFRESH_BITS => REFRESH_BITS)
                                  port map (clk => CLK100MHZ, rst => rst, chars => chars, dots => dots,
                                            AN => AN, SEG => SEG, DP => DP);

    -- Audio feedback
    BZ: entity work.Buzzer_Ctrl generic map (HALF_OK => HALF_OK, HALF_FAIL => HALF_FAIL,
                                             LEN_OK => LEN_OK, LEN_FAIL => LEN_FAIL)
                                port map (clk => CLK100MHZ, rst => rst, state => state, buzzer => BUZZER);

end Behavioral;
