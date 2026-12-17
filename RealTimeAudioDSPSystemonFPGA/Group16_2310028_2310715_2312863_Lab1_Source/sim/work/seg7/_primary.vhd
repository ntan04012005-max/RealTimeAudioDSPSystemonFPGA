library verilog;
use verilog.vl_types.all;
entity seg7 is
    port(
        code            : in     vl_logic_vector(4 downto 0);
        seg_n           : out    vl_logic_vector(6 downto 0)
    );
end seg7;
