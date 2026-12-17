library verilog;
use verilog.vl_types.all;
entity nco is
    generic(
        W               : integer := 32
    );
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        en              : in     vl_logic;
        inc             : in     vl_logic_vector;
        phase           : out    vl_logic_vector;
        wrap            : out    vl_logic
    );
    attribute mti_svvh_generic_type : integer;
    attribute mti_svvh_generic_type of W : constant is 1;
end nco;
