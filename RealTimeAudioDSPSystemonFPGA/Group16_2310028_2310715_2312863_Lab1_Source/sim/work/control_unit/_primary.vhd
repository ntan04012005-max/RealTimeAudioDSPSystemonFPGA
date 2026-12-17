library verilog;
use verilog.vl_types.all;
entity control_unit is
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        up              : in     vl_logic;
        down            : in     vl_logic;
        preset          : in     vl_logic;
        target          : in     vl_logic_vector(2 downto 0);
        step_sel        : in     vl_logic_vector(1 downto 0);
        freq_hz         : out    vl_logic_vector(14 downto 0);
        amp             : out    vl_logic_vector(4 downto 0);
        duty_pct        : out    vl_logic_vector(6 downto 0);
        namp            : out    vl_logic_vector(4 downto 0);
        nfreq_hz        : out    vl_logic_vector(14 downto 0);
        wave_inc        : out    vl_logic_vector(31 downto 0);
        noise_inc       : out    vl_logic_vector(31 downto 0);
        disp_value      : out    vl_logic_vector(16 downto 0);
        disp_target     : out    vl_logic_vector(2 downto 0)
    );
end control_unit;
