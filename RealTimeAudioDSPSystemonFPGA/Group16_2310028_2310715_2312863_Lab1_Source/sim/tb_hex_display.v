`timescale 1ns/1ps
// hex_display test: reads the six 7-segment patterns back into characters and
// compares the result with what a person should see on the board.
module tb_hex_display;
    reg  [16:0] value  = 17'd0;
    reg  [2:0]  target = 3'd0;
    wire [6:0]  hex0, hex1, hex2, hex3, hex4, hex5;

    hex_display dut (.value(value), .target(target),
                     .hex0(hex0), .hex1(hex1), .hex2(hex2), .hex3(hex3), .hex4(hex4), .hex5(hex5));

    integer errors = 0, checks = 0;

    // active-low segment pattern -> printable character
    function [7:0] to_char(input [6:0] seg_n);
        case (~seg_n)
            7'h3F: to_char = "0";  7'h06: to_char = "1";  7'h5B: to_char = "2";
            7'h4F: to_char = "3";  7'h66: to_char = "4";  7'h6D: to_char = "5";
            7'h7D: to_char = "6";  7'h07: to_char = "7";  7'h7F: to_char = "8";
            7'h6F: to_char = "9";  7'h77: to_char = "A";  7'h5E: to_char = "d";
            7'h71: to_char = "F";  7'h54: to_char = "n";  7'h50: to_char = "r";
            7'h40: to_char = "-";  7'h00: to_char = " ";
            default: to_char = "?";
        endcase
    endfunction

    task show(input [16:0] v, input [2:0] t, input [8*6-1:0] expected);
        reg [8*6-1:0] got;
        begin
            value = v; target = t;
            #10;
            got = {to_char(hex5), to_char(hex4), to_char(hex3), to_char(hex2), to_char(hex1), to_char(hex0)};
            checks = checks + 1;
            if (got !== expected) begin
                errors = errors + 1;
                $display("  FAIL: value %0d target %0d -> [%s], expected [%s]", v, t, got, expected);
            end else
                $display("  value %5d target %0d -> [%s]", v, t, got);
        end
    endtask

    initial begin
        $display("=== tb_hex_display ===");
        show(17'd1000,  3'd0, "F 1000");
        show(17'd20000, 3'd0, "F20000");
        show(17'd1,     3'd0, "F    1");
        show(17'd12,    3'd1, "A   12");
        show(17'd0,     3'd1, "A    0");
        show(17'd25,    3'd2, "d   25");
        show(17'd16,    3'd3, "n   16");
        show(17'd5000,  3'd4, "r 5000");
        show(17'd10203, 3'd4, "r10203");   // zeros inside the number stay visible
        show(17'd99999, 3'd0, "F99999");   // largest 5-digit value
        show(17'd7,     3'd6, "F    7");   // unused targets show F

        if (errors == 0) $display("RESULT tb_hex_display PASS (%0d checks)", checks);
        else             $display("RESULT tb_hex_display FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
