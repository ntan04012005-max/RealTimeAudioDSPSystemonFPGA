library verilog;
use verilog.vl_types.all;
entity wave_core is
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        tick            : in     vl_logic;
        wave_inc        : in     vl_logic_vector(31 downto 0);
        wave_sel        : in     vl_logic_vector(2 downto 0);
        duty_pct        : in     vl_logic_vector(6 downto 0);
        amp             : in     vl_logic_vector(4 downto 0);
        noise_en        : in     vl_logic;
        noise_type      : in     vl_logic;
        noise_inc       : in     vl_logic_vector(31 downto 0);
        namp            : in     vl_logic_vector(4 downto 0);
        sample          : out    vl_logic_vector(23 downto 0);
        clipped         : out    vl_logic;
        dbg_wave        : out    vl_logic_vector(15 downto 0);
        dbg_noise       : out    vl_logic_vector(15 downto 0)
    );
end wave_core;
