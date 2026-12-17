library verilog;
use verilog.vl_types.all;
entity wm8731_model is
    port(
        scl             : in     vl_logic;
        sda             : inout  vl_logic;
        force_nack      : in     vl_logic;
        bclk            : in     vl_logic;
        lrck            : in     vl_logic;
        dacdat          : in     vl_logic
    );
end wm8731_model;
