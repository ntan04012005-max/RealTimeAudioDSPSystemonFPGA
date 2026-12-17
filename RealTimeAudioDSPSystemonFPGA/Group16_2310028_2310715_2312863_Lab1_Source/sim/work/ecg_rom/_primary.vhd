library verilog;
use verilog.vl_types.all;
entity ecg_rom is
    port(
        clk             : in     vl_logic;
        addr            : in     vl_logic_vector(9 downto 0);
        q               : out    vl_logic_vector(15 downto 0)
    );
end ecg_rom;
