// Hien thi thong so dang chinh tren 6 LED 7 doan:
// HEX5 = chu cai cua thong so (F, A, d, n, r), HEX4..HEX0 = gia tri thap phan,
// tat cac so 0 o dau. LED 7 doan cua DE10-Standard tich cuc muc thap.
module hex_display (
    input  wire [16:0] value,   // gia tri can hien thi
    input  wire [2:0]  target,   // thong so dang chinh (0..4)
    output wire [6:0]  hex0,
    output wire [6:0]  hex1,
    output wire [6:0]  hex2,
    output wire [6:0]  hex3,
    output wire [6:0]  hex4,
    output wire [6:0]  hex5
);
    // Ma chu cai: 10 A, 11 d, 12 F, 13 n, 14 r; 31 = tat
    localparam [4:0] L_A = 5'd10, L_D = 5'd11, L_F = 5'd12, L_N = 5'd13, L_R = 5'd14, BLANK = 5'd31;

    wire [19:0] bcd;   // 5 chu so BCD, moi chu so 4 bit
    bin2bcd u_bcd (.bin(value), .bcd(bcd));   // doi nhi phan -> BCD

    // Tach 5 chu so: d4 hang chuc nghin ... d0 hang don vi
    wire [3:0] d4 = bcd[19:16];
    wire [3:0] d3 = bcd[15:12];
    wire [3:0] d2 = bcd[11:8];
    wire [3:0] d1 = bcd[7:4];
    wire [3:0] d0 = bcd[3:0];

    // zN = 1: chu so N va moi chu so ben trai deu la 0 -> tat
    wire z4 = (d4 == 4'd0);
    wire z3 = z4 && (d3 == 4'd0);
    wire z2 = z3 && (d2 == 4'd0);
    wire z1 = z2 && (d1 == 4'd0);

    // Chon chu cai theo thong so
    reg [4:0] letter;
    always @(*) begin
        case (target)
            3'd1:    letter = L_A;
            3'd2:    letter = L_D;
            3'd3:    letter = L_N;
            3'd4:    letter = L_R;
            default: letter = L_F;
        endcase
    end

    // 6 bo ma hoa 7 doan; hang don vi (d0) luon hien
    seg7 u0 (.code({1'b0, d0}),             .seg_n(hex0));
    seg7 u1 (.code(z1 ? BLANK : {1'b0, d1}), .seg_n(hex1));
    seg7 u2 (.code(z2 ? BLANK : {1'b0, d2}), .seg_n(hex2));
    seg7 u3 (.code(z3 ? BLANK : {1'b0, d3}), .seg_n(hex3));
    seg7 u4 (.code(z4 ? BLANK : {1'b0, d4}), .seg_n(hex4));
    seg7 u5 (.code(letter),                 .seg_n(hex5));
endmodule

// Doi nhi phan sang BCD, thuat toan double dabble (to hop). 17 bit vao -> 5 chu so.
module bin2bcd (
    input  wire [16:0] bin,
    output reg  [19:0] bcd
);
    integer i, j;
    always @(*) begin
        bcd = 20'd0;
        for (i = 16; i >= 0; i = i - 1) begin   // day lan luot tung bit, tu bit cao
            // chu so nao >= 5 thi cong 3 truoc khi dich (dich = nhan doi)
            for (j = 0; j < 5; j = j + 1)
                if (bcd[4*j +: 4] >= 4'd5)
                    bcd[4*j +: 4] = bcd[4*j +: 4] + 4'd3;
            bcd = {bcd[18:0], bin[i]};   // dich trai, dua bit tiep theo vao
        end
    end
endmodule

// Ma hoa 7 doan, dau ra tich cuc muc thap, bit 0 = doan a ... bit 6 = doan g.
// code 0-9 la chu so, 10 A, 11 d, 12 F, 13 n, 14 r, 15 '-', con lai tat.
module seg7 (
    input  wire [4:0] code,
    output wire [6:0] seg_n
);
    reg [6:0] s;
    always @(*) begin
        case (code)
            5'd0:    s = 7'h3F;
            5'd1:    s = 7'h06;
            5'd2:    s = 7'h5B;
            5'd3:    s = 7'h4F;
            5'd4:    s = 7'h66;
            5'd5:    s = 7'h6D;
            5'd6:    s = 7'h7D;
            5'd7:    s = 7'h07;
            5'd8:    s = 7'h7F;
            5'd9:    s = 7'h6F;
            5'd10:   s = 7'h77;
            5'd11:   s = 7'h5E;
            5'd12:   s = 7'h71;
            5'd13:   s = 7'h54;
            5'd14:   s = 7'h50;
            5'd15:   s = 7'h40;
            default: s = 7'h00;
        endcase
    end
    assign seg_n = ~s;   // LED sang khi chan = 0 nen dao bit
endmodule
