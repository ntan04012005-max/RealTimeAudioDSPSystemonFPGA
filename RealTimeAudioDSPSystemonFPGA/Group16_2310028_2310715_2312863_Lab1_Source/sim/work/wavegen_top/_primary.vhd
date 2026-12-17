library verilog;
use verilog.vl_types.all;
entity wavegen_top is
    generic(
        SIM             : integer := 0
    );
    port(
        CLOCK_50        : in     vl_logic;
        KEY             : in     vl_logic_vector(3 downto 0);
        SW              : in     vl_logic_vector(9 downto 0);
        LEDR            : out    vl_logic_vector(9 downto 0);
        HEX0            : out    vl_logic_vector(6 downto 0);
        HEX1            : out    vl_logic_vector(6 downto 0);
        HEX2            : out    vl_logic_vector(6 downto 0);
        HEX3            : out    vl_logic_vector(6 downto 0);
        HEX4            : out    vl_logic_vector(6 downto 0);
        HEX5            : out    vl_logic_vector(6 downto 0);
        AUD_XCK         : out    vl_logic;
        AUD_BCLK        : out    vl_logic;
        AUD_DACLRCK     : out    vl_logic;
        AUD_DACDAT      : out    vl_logic;
        AUD_ADCLRCK     : out    vl_logic;
        AUD_ADCDAT      : in     vl_logic;
        FPGA_I2C_SCLK   : out    vl_logic;
        FPGA_I2C_SDAT   : inout  vl_logic
    );
    attribute mti_svvh_generic_type : integer;
    attribute mti_svvh_generic_type of SIM : constant is 1;
end wavegen_top;
