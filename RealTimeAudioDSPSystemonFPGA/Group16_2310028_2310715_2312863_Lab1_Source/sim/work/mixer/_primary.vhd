library verilog;
use verilog.vl_types.all;
entity mixer is
    port(
        clk             : in     vl_logic;
        wave            : in     vl_logic_vector(15 downto 0);
        noise           : in     vl_logic_vector(15 downto 0);
        amp             : in     vl_logic_vector(4 downto 0);
        namp            : in     vl_logic_vector(4 downto 0);
        noise_en        : in     vl_logic;
        sample          : out    vl_logic_vector(23 downto 0);
        clipped         : out    vl_logic
    );
end mixer;
