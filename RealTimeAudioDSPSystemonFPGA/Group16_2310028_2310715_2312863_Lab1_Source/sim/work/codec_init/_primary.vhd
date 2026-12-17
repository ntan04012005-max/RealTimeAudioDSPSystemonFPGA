library verilog;
use verilog.vl_types.all;
entity codec_init is
    generic(
        I2C_DIV         : integer := 30;
        INIT_DELAY      : vl_logic_vector(23 downto 0) := (Hi0, Hi0, Hi0, Hi0, Hi0, Hi0, Hi0, Hi1, Hi1, Hi1, Hi0, Hi1, Hi0, Hi1, Hi0, Hi0, Hi1, Hi1, Hi0, Hi0, Hi0, Hi0, Hi0, Hi0)
    );
    port(
        clk             : in     vl_logic;
        rst_n           : in     vl_logic;
        done            : out    vl_logic;
        nack_seen       : out    vl_logic;
        scl_low         : out    vl_logic;
        sda_low         : out    vl_logic;
        sda_in          : in     vl_logic
    );
    attribute mti_svvh_generic_type : integer;
    attribute mti_svvh_generic_type of I2C_DIV : constant is 1;
    attribute mti_svvh_generic_type of INIT_DELAY : constant is 2;
end codec_init;
