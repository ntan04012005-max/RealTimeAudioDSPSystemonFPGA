// IIR ban goc (khong gap): NSEC khau biquad noi tiep dang Direct Form I, moi
// khau co 5 bo nhan rieng (tong cong 5*NSEC bo nhan).
//
//   khau s:  y = b0*v + b1*x1 + b2*x2 + (-a1)*y1 + (-a2)*y2
//               x2 <= x1, x1 <= v, y2 <= y1, y1 <= y
//
// Gia tri ben trong co them G bit phan le bao ve (dau vao v = x << G) trong
// thanh ghi SW bit, giu nhieu lam tron va dao dong gioi han rat nho so voi ngo ra
// 16 bit. Moi khau duoc lam tron va bao hoa o ngo ra cua no. Cac khau
// co pipeline (mot thanh ghi giua hai khau), nen duong tre dai nhat chi la mot
// khau: 5 phep nhan + cay cong. Do tre: NSEC + 1 clk tu en toi valid
// (khau s chay sau en s clk, ngo ra duoc lam tron sau do 1 clk).
// Trung tung bit voi iir_folded.
(* multstyle = "dsp" *)
module iir_baseline #(
    parameter NSEC = 2,
    parameter CW   = 20,      // do rong he so
    parameter CF   = 18,      // so bit phan le cua he so
    parameter SW   = 26,      // do rong trang thai
    parameter G    = 8,       // so bit phan le bao ve
    parameter AW   = 49       // SW + CW + 3
)(
    input  wire               clk,
    input  wire               rst_n,
    input  wire               en,
    input  wire signed [15:0] x,
    output reg  signed [15:0] y,
    output reg                valid
);
`include "iir_coefs.vh"

    localparam signed [SW-1:0] SMAX = {1'b0, {(SW-1){1'b1}}};
    localparam signed [SW-1:0] SMIN = {1'b1, {(SW-1){1'b0}}};

    reg signed [SW-1:0] x1 [0:NSEC-1];
    reg signed [SW-1:0] x2 [0:NSEC-1];
    reg signed [SW-1:0] y1 [0:NSEC-1];
    reg signed [SW-1:0] y2 [0:NSEC-1];
    reg signed [SW-1:0] yo [0:NSEC-1];       // ngo ra cac khau (thanh ghi pipeline)
    reg  [NSEC-1:0]     e;                   // en tre 1 .. NSEC clk
    wire [NSEC:0]       r = {e, en};         // r[s] = khau s chay o clk nay, r[NSEC] = xuat ket qua

    // dau vao va ngo ra moi cua cac khau (to hop, moi khau mot datapath)
    reg signed [SW-1:0] v    [0:NSEC-1];
    reg signed [AW-1:0] acc  [0:NSEC-1];
    reg signed [AW-1:0] rnd  [0:NSEC-1];
    reg signed [SW-1:0] ynew [0:NSEC-1];
    integer s;
    always @(*) begin
        for (s = 0; s < NSEC; s = s + 1) begin
            v[s]   = (s == 0) ? ($signed(x) <<< G) : yo[(s == 0) ? 0 : s - 1];
            acc[s] = $signed(iir_coef(5*s + 0)) * v[s]
                   + $signed(iir_coef(5*s + 1)) * x1[s]
                   + $signed(iir_coef(5*s + 2)) * x2[s]
                   + $signed(iir_coef(5*s + 3)) * y1[s]
                   + $signed(iir_coef(5*s + 4)) * y2[s];
            rnd[s] = (acc[s] + (1 <<< (CF - 1))) >>> CF;
            ynew[s] = (rnd[s] > SMAX) ? SMAX : (rnd[s] < SMIN) ? SMIN : rnd[s][SW-1:0];
        end
    end

    wire signed [SW-1:0] ylast = yo[NSEC-1];
    wire signed [SW:0]   yr    = ($signed({ylast[SW-1], ylast}) + (1 <<< (G - 1))) >>> G;

    integer k;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (k = 0; k < NSEC; k = k + 1) begin
                x1[k] <= 0; x2[k] <= 0; y1[k] <= 0; y2[k] <= 0; yo[k] <= 0;
            end
            e <= 0; y <= 16'sd0; valid <= 1'b0;
        end else begin
            e     <= r[NSEC-1:0];
            valid <= 1'b0;
            for (k = 0; k < NSEC; k = k + 1) begin
                if (r[k]) begin
                    x2[k] <= x1[k];  x1[k] <= v[k];
                    y2[k] <= y1[k];  y1[k] <= ynew[k];
                    yo[k] <= ynew[k];
                end
            end
            if (r[NSEC]) begin
                y <= (yr >  32767) ?  16'sd32767 :
                     (yr < -32768) ? 16'sh8000   : yr[15:0];
                valid <= 1'b1;
            end
        end
    end
endmodule
