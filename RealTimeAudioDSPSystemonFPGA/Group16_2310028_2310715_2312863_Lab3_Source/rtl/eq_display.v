// Hien dai dang chinh va gain cua no len sau LED 7 doan:
//   HEX5 = chu cua dai: L bass, C mid (giua), H treble, A ca ba dai
//   HEX3..HEX1 = gain theo dB co dau (-12 .. 12), HEX0 = 'd'
//   vi du "L  -12d", "C   -6d", "H   12d", "L    0d"
// LED 7 doan cua DE10-Standard sang o muc thap.
module eq_display (
    input  wire [1:0] band,
    input  wire [3:0] idx,       // muc gain 0..8 = -12..+12 dB
    output wire [6:0] hex0,
    output wire [6:0] hex1,
    output wire [6:0] hex2,
    output wire [6:0] hex3,
    output wire [6:0] hex4,
    output wire [6:0] hex5
);
    localparam [4:0] MINUS = 5'd16, C_L = 5'd17, C_C = 5'd18, C_H = 5'd19, C_A = 5'd20, C_D = 5'd21, BLANK = 5'd31;

    wire       neg   = (idx < 4'd4);
    wire [4:0] db3   = 5'd3 * {1'b0, idx};                                   // 0 .. 24
    wire [4:0] mag5  = neg ? (5'd12 - db3) : (db3 - 5'd12);                  // |dB| = 0 .. 12
    wire [3:0] mag   = mag5[3:0];
    wire       tens  = (mag >= 4'd10);
    wire [3:0] units = tens ? mag - 4'd10 : mag;

    reg [4:0] c5, c3, c2, c1;
    always @(*) begin
        case (band)
            2'b00:   c5 = C_L;
            2'b01:   c5 = C_C;
            2'b10:   c5 = C_H;
            default: c5 = C_A;
        endcase
        c1 = {1'b0, units};
        if (tens) begin
            c3 = neg ? MINUS : BLANK;
            c2 = 5'd1;
        end else begin
            c3 = BLANK;
            c2 = neg ? MINUS : BLANK;
        end
    end

    function [6:0] seg(input [4:0] code);      // muc cao = sang, bit 0 = doan a .. bit 6 = doan g
        case (code)
            5'd0:  seg = 7'h3F;  5'd1: seg = 7'h06;  5'd2: seg = 7'h5B;  5'd3: seg = 7'h4F;
            5'd4:  seg = 7'h66;  5'd5: seg = 7'h6D;  5'd6: seg = 7'h7D;  5'd7: seg = 7'h07;
            5'd8:  seg = 7'h7F;  5'd9: seg = 7'h6F;
            MINUS: seg = 7'h40;
            C_L:   seg = 7'h38;
            C_C:   seg = 7'h39;
            C_H:   seg = 7'h76;
            C_A:   seg = 7'h77;
            C_D:   seg = 7'h5E;
            default: seg = 7'h00;
        endcase
    endfunction

    assign hex5 = ~seg(c5);
    assign hex4 = ~seg(BLANK);
    assign hex3 = ~seg(c3);
    assign hex2 = ~seg(c2);
    assign hex1 = ~seg(c1);
    assign hex0 = ~seg(C_D);
endmodule
