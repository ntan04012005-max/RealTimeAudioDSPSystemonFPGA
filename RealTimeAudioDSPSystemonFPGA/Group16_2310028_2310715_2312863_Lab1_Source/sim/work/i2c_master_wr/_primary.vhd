library verilog;
use verilog.vl_types.all;
entity i2c_master_wr is
    generic(
        DIV             : integer := 30
    );
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        start           : in     vl_logic;
        data            : in     vl_logic_vector(23 downto 0);
        busy            : out    vl_logic;
        done            : out    vl_logic;
        nack            : out    vl_logic;
        scl_low         : out    vl_logic;
        sda_low         : out    vl_logic;
        sda_in          : in     vl_logic
    );
    attribute mti_svvh_generic_type : integer;
    attribute mti_svvh_generic_type of DIV : constant is 1;
end i2c_master_wr;
