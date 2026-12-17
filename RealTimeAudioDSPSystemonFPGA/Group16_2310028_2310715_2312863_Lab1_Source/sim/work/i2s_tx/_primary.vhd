library verilog;
use verilog.vl_types.all;
entity i2s_tx is
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        sample_l        : in     vl_logic_vector(23 downto 0);
        sample_r        : in     vl_logic_vector(23 downto 0);
        bclk            : out    vl_logic;
        lrck            : out    vl_logic;
        dacdat          : out    vl_logic;
        sample_req      : out    vl_logic
    );
end i2s_tx;
