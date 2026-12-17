// FIR gap: TAPS phep nhan cua mot mau ra duoc chia theo thoi gian cho
// P = TAPS / FOLD bo nhan-cong don (he so gap FOLD).
//
//   MAC p, nhip c (c = 0 .. FOLD-1):  acc[p] += h[p*FOLD + c] * x[n - (p*FOLD + c)]
//   y[n] = round( acc[0] + ... + acc[P-1] )
//
// Lich su mau la thanh ghi dich d[0..TAPS-1] (d[0] = moi nhat), nen moi
// MAC chi can mot bo chon FOLD:1 cho du lieu va mot ROM he so FOLD o.
// Phan cung: P bo nhan thay vi TAPS. Thoi gian: FOLD clk moi mau,
// nen toc do mau vao toi da la f_clk / (FOLD + 2).
// Do tre: FOLD + 2 clk tu en toi valid (nap mau, FOLD nhip MAC, xuat ket qua).
// Trung tung bit voi fir_baseline.
(* multstyle = "dsp" *)
module fir_folded #(
    parameter TAPS = 64,
    parameter FOLD = 8,       // he so gap, phai chia het TAPS
    parameter CW   = 18,
    parameter CF   = 19,
    parameter AW   = 40
)(
    input  wire               clk,
    input  wire               rst_n,
    input  wire               en,
    input  wire signed [15:0] x,
    output reg  signed [15:0] y,
    output reg                valid
);
`include "fir_coefs.vh"

    localparam P = TAPS / FOLD;

    reg signed [15:0]   d   [0:TAPS-1];
    reg signed [AW-1:0] acc [0:P-1];
    reg [7:0] c;              // nhip gap 0 .. FOLD-1
    reg       run, fin;

    // tong cua P bo cong don rieng (cay cong, dung mot lan moi mau)
    reg signed [AW-1:0] total;
    integer p;
    always @(*) begin
        total = {AW{1'b0}};
        for (p = 0; p < P; p = p + 1) total = total + acc[p];
    end
    wire signed [AW-1:0] rnd = (total + (1 <<< (CF - 1))) >>> CF;

    integer k;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (k = 0; k < TAPS; k = k + 1) d[k] <= 16'sd0;
            for (k = 0; k < P; k = k + 1) acc[k] <= {AW{1'b0}};
            c <= 8'd0; run <= 1'b0; fin <= 1'b0;
            y <= 16'sd0; valid <= 1'b0;
        end else begin
            valid <= 1'b0;
            fin   <= 1'b0;
            if (en) begin                              // dich mau moi vao, bat dau tinh
                d[0] <= x;
                for (k = 1; k < TAPS; k = k + 1) d[k] <= d[k - 1];
                c   <= 8'd0;
                run <= 1'b1;
            end else if (run) begin                    // FOLD nhip nhan-cong don
                for (k = 0; k < P; k = k + 1)
                    acc[k] <= ((c == 0) ? $signed({AW{1'b0}}) : acc[k])
                              + $signed(fir_coef(k * FOLD + c)) * d[k * FOLD + c];
                if (c == FOLD - 1) begin
                    run <= 1'b0;
                    fin <= 1'b1;
                end
                c <= c + 1'b1;
            end
            if (fin) begin                             // cong cac tong rieng, lam tron, bao hoa
                y <= (rnd >  32767) ?  16'sd32767 :
                     (rnd < -32768) ? 16'sh8000   : rnd[15:0];
                valid <= 1'b1;
            end
        end
    end
endmodule
