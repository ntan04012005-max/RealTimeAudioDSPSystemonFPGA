// FIR ban goc (khong gap): dang truc tiep chuyen vi, moi tap mot bo nhan.
//
//   y[n] = sum_{k=0}^{TAPS-1} h[k] * x[n-k]
//   s[k] <= h[k]*x + s[k+1]  (k = 1 .. TAPS-2),  s[TAPS-1] <= h[TAPS-1]*x,  y = h[0]*x + s[1]
//
// Moi tich chi qua mot bo cong va mot thanh ghi, nen duong tre dai nhat la
// mot phep nhan-cong du co bao nhieu tap. Ca TAPS tich duoc tinh
// trong cung mot clk: co the nhan 1 mau moi clk (en moi clk).
// Cac tong rieng giu du do chinh xac; chi ngo ra cuoi cung moi duoc lam tron va
// bao hoa, nen ket qua trung tung bit voi ban gap.
// Do tre: y/valid co sau en 1 clk.
(* multstyle = "dsp" *)
module fir_baseline #(
    parameter TAPS = 64,
    parameter CW   = 18,      // do rong he so
    parameter CF   = 19,      // so bit phan le cua he so
    parameter AW   = 40       // do rong bo cong don: 16 + 18 + log2(64)
)(
    input  wire               clk,
    input  wire               rst_n,
    input  wire               en,       // xung 1 clk: co mau vao moi
    input  wire signed [15:0] x,
    output reg  signed [15:0] y,
    output reg                valid     // xung 1 clk: y vua cap nhat
);
`include "fir_coefs.vh"

    reg  signed [AW-1:0] s [1:TAPS-1];
    wire signed [AW-1:0] acc = $signed(fir_coef(0)) * x + s[1];
    wire signed [AW-1:0] rnd = (acc + (1 <<< (CF - 1))) >>> CF;

    integer k;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (k = 1; k < TAPS; k = k + 1) s[k] <= {AW{1'b0}};
            y <= 16'sd0; valid <= 1'b0;
        end else begin
            valid <= en;
            if (en) begin
                for (k = 1; k < TAPS - 1; k = k + 1)
                    s[k] <= $signed(fir_coef(k)) * x + s[k + 1];
                s[TAPS - 1] <= $signed(fir_coef(TAPS - 1)) * x;
                y <= (rnd >  32767) ?  16'sd32767 :
                     (rnd < -32768) ? 16'sh8000   : rnd[15:0];
            end
        end
    end
endmodule
