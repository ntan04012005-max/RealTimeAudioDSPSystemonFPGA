library verilog;
use verilog.vl_types.all;
entity hex_display is
    port(
        value           : in     vl_logic_vector(16 downto 0);
        target          : in     vl_logic_vector(2 downto 0);
        hex0            : out    vl_logic_vector(6 downto 0);
        hex1            : out    vl_logic_vector(6 downto 0);
        hex2            : out    vl_logic_vector(6 downto 0);
        hex3            : out    vl_logic_vector(6 downto 0);
        hex4            : out    vl_logic_vector(6 downto 0);
        hex5            : out    vl_logic_vector(6 downto 0)
    );
end hex_display;
