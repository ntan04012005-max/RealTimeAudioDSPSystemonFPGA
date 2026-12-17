// Loi equalizer am thanh 3 dai, gap (folding) ve MOT bo nhan va MOT bo tich luy.
//
//   bass   = LP250 -> LP250 -> AP4k          (khau 0, 1, 2)
//   chung  = HP250 -> HP250                  (khau 3, 4)
//   mid    = chung  -> LP4k -> LP4k          (khau 5, 6)
//   treble = chung  -> HP4k -> HP4k          (khau 7, 8)
//   ngo ra = g_bass*bass + g_mid*mid + g_treble*treble
//
// Moi khau la mot biquad dang truc tiep I (bo phan tan Linkwitz-Riley, he so nam
// trong eq_coefs.vh):  y = b0*v + b1*x1 + b2*x2 + (-a1)*y1 + (-a2)*y2
// Lich tinh sau xung en (moi clock mot phep nhan):
//   45 clock : khau s = 0..8, so hang k = 0..4  (acc = (k == 0 ? 0 : acc) + coef * toan hang)
//              o k = 4, ngo ra cua khau duoc lam tron, bao hoa va cap nhat trang thai
//    3 clock : gain g = 0..2 (bass, mid, treble):  acc = (g == 0 ? 0 : acc) + gain * dai
//              o g = 2, tong duoc lam tron va bao hoa -> y, valid
// Do tre 49 clock (en -> valid); hai mau vao phai cach nhau it nhat 49 clock.
// Ngo vao cua mang loc la x << (G-1) (headroom 6 dB) hoac x << (G-2) (12 dB, hr12 = 1),
// ngo ra la tong >> G, nen khi ca 3 gain = 0 dB thi equalizer cho ra x/2 hoac x/4.
// Khop tung bit voi scripts/design_eq.py (ham eq_model).
(* multstyle = "dsp" *)
module eq_core #(
    parameter CW = 27,       // so bit cua he so
    parameter CF = 24,       // so bit phan le cua he so
    parameter SW = 27,       // so bit cua bien trang thai
    parameter G  = 10,       // so bit bao ve (phan le) cua trang thai
    parameter GW = 16,       // so bit cua gain (khong dau)
    parameter GF = 12,       // so bit phan le cua gain
    parameter AW = 60        // so bit cua bo tich luy
)(
    input  wire               clk,
    input  wire               rst_n,
    input  wire               en,        // xung 1 clk: co mau vao moi
    input  wire signed [15:0] x,
    input  wire               hr12,      // 1 = headroom 12 dB, 0 = 6 dB
    input  wire        [3:0]  gb,        // muc gain bass     0..8 = -12..+12 dB
    input  wire        [3:0]  gm,        // muc gain mid
    input  wire        [3:0]  gt,        // muc gain treble
    output reg  signed [15:0] y,
    output reg                valid,     // xung 1 clk: y vua cap nhat
    output reg                clip       // mau nay bi bao hoa o ngo ra
);
`include "eq_coefs.vh"

    localparam NS = 9;
    localparam signed [SW-1:0] SMAX = {1'b0, {(SW-1){1'b1}}};
    localparam signed [SW-1:0] SMIN = {1'b1, {(SW-1){1'b0}}};

    // ngo vao cua tung khau: 15 = ngo vao v0 cua equalizer, so khac = khau dung truoc
    function [3:0] src_of(input [3:0] s);
        case (s)
            4'd0:    src_of = 4'd15;     // bass LP250 #1   <- ngo vao
            4'd1:    src_of = 4'd0;      // bass LP250 #2
            4'd2:    src_of = 4'd1;      // bass AP4k
            4'd3:    src_of = 4'd15;     // HP250 #1        <- ngo vao
            4'd4:    src_of = 4'd3;      // HP250 #2
            4'd5:    src_of = 4'd4;      // mid LP4k #1     <- HP250
            4'd6:    src_of = 4'd5;      // mid LP4k #2
            4'd7:    src_of = 4'd4;      // treble HP4k #1  <- HP250
            default: src_of = 4'd7;      // treble HP4k #2
        endcase
    endfunction

    reg signed [SW-1:0] x1 [0:NS-1];
    reg signed [SW-1:0] x2 [0:NS-1];
    reg signed [SW-1:0] y1 [0:NS-1];
    reg signed [SW-1:0] y2 [0:NS-1];
    reg signed [SW-1:0] v0;                    // ngo vao mang loc cua mau nay
    reg        [3:0]    gi0, gi1, gi2;         // 3 muc gain, chot cung luc voi mau
    reg        [3:0]    sec;                   // khau 0..8
    reg        [2:0]    k;                     // so hang 0..4
    reg        [1:0]    g;                     // so hang gain 0..2
    reg                 gph, run;              // dang o pha gain, dang ban
    reg signed [AW-1:0] acc;

    // ---------------- datapath dung chung duy nhat ----------------
    wire [3:0]          src   = src_of(sec);
    wire signed [SW-1:0] v_sec = (src == 4'd15) ? v0 : y1[src];

    reg  signed [SW-1:0] opnd;
    reg  signed [CW-1:0] coef;
    always @(*) begin
        if (gph) begin
            case (g)
                2'd0:    begin opnd = y1[2]; coef = $signed({{(CW-GW){1'b0}}, eq_gain(gi0)}); end
                2'd1:    begin opnd = y1[6]; coef = $signed({{(CW-GW){1'b0}}, eq_gain(gi1)}); end
                default: begin opnd = y1[8]; coef = $signed({{(CW-GW){1'b0}}, eq_gain(gi1)}); end
            endcase
        end else begin
            case (k)
                3'd0:    opnd = v_sec;
                3'd1:    opnd = x1[sec];
                3'd2:    opnd = x2[sec];
                3'd3:    opnd = y1[sec];
                default: opnd = y2[sec];
            endcase
            coef = eq_coef(5 * sec + k);
        end
    end

    wire                    first = gph ? (g == 2'd0) : (k == 3'd0);
    wire signed [CW+SW-1:0] prod  = coef * opnd;
    wire signed [AW-1:0]    acc_n = (first ? $signed({AW{1'b0}}) : acc) + prod;

    // cuoi mot khau: lam tron, bao hoa ve SW bit
    wire signed [AW-1:0] rnd_s = (acc_n + (1 <<< (CF - 1))) >>> CF;
    wire signed [SW-1:0] ysec  = (rnd_s > SMAX) ? SMAX : (rnd_s < SMIN) ? SMIN : rnd_s[SW-1:0];

    // cuoi pha gain: lam tron tong 3 dai da nhan gain, bao hoa, bo cac bit bao ve
    wire signed [AW-1:0] s_raw = (acc_n + (1 <<< (GF - 1))) >>> GF;
    wire                 s_ovf = (s_raw > SMAX) || (s_raw < SMIN);
    wire signed [SW-1:0] s_sat = s_ovf ? ((s_raw < 0) ? SMIN : SMAX) : s_raw[SW-1:0];
    localparam signed [SW:0] HALF_G = 1 <<< (G - 1);          // 0.5 LSB cua ngo ra
    wire signed [SW:0]   o_raw = ($signed({s_sat[SW-1], s_sat}) + HALF_G) >>> G;
    wire                 o_ovf = (o_raw > 32767) || (o_raw < -32768);
    wire signed [15:0]   o_sat = (o_raw > 32767) ? 16'sh7FFF : (o_raw < -32768) ? 16'sh8000 : o_raw[15:0];

    integer i;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < NS; i = i + 1) begin
                x1[i] <= 0; x2[i] <= 0; y1[i] <= 0; y2[i] <= 0;
            end
            v0 <= 0; acc <= 0; sec <= 0; k <= 0; g <= 0; gph <= 1'b0; run <= 1'b0;
            gi0 <= 4'd4; gi1 <= 4'd4; gi2 <= 4'd4;
            y <= 16'sd0; valid <= 1'b0; clip <= 1'b0;
        end else begin
            valid <= 1'b0;
            if (en) begin
                v0  <= hr12 ? ($signed(x) <<< (G - 2)) : ($signed(x) <<< (G - 1));
                gi0 <= gb; gi1 <= gm; gi2 <= gt;
                sec <= 4'd0; k <= 3'd0; g <= 2'd0; gph <= 1'b0; run <= 1'b1;
            end else if (run) begin
                acc <= acc_n;
                if (!gph) begin
                    if (k == 3'd4) begin                       // tinh xong mot khau
                        x2[sec] <= x1[sec];  x1[sec] <= v_sec;
                        y2[sec] <= y1[sec];  y1[sec] <= ysec;
                        k <= 3'd0;
                        if (sec == NS - 1) gph <= 1'b1;
                        else               sec <= sec + 1'b1;
                    end else
                        k <= k + 1'b1;
                end else begin
                    if (g == 2'd2) begin                       // tinh xong tong 3 dai
                        run   <= 1'b0;
                        y     <= o_sat;
                        clip  <= s_ovf | o_ovf;
                        valid <= 1'b1;
                    end else
                        g <= g + 1'b1;
                end
            end
        end
    end
endmodule
