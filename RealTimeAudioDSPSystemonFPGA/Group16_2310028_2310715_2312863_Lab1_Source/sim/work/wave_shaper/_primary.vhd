library verilog;
use verilog.vl_types.all;
entity wave_shaper is
    port(
        clk             : in     vl_logic;
        phase           : in     vl_logic_vector(31 downto 0);
        sel             : in     vl_logic_vector(2 downto 0);
        duty_pct        : in     vl_logic_vector(6 downto 0);
        wave            : out    vl_logic_vector(15 downto 0)
    );
end wave_shaper;
