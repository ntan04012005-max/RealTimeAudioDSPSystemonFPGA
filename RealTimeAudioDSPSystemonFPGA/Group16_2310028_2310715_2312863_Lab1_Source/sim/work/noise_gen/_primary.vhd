library verilog;
use verilog.vl_types.all;
entity noise_gen is
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        tick            : in     vl_logic;
        noise_inc       : in     vl_logic_vector(31 downto 0);
        noise_type      : in     vl_logic;
        noise           : out    vl_logic_vector(15 downto 0)
    );
end noise_gen;
