// IIR gap: ca 5*NSEC phep nhan cua mot mau ra dung chung MOT
// bo nhan va MOT bo cong don (he so gap 5*NSEC).
//
//   nhip (khau s, phep nhan k):  acc = (k == 0 ? 0 : acc) + coef[5s+k] * toan hang
//     k: 0 b0*v   1 b1*x1   2 b2*x2   3 (-a1)*y1   4 (-a2)*y2
//   o k = 4, ngo ra cua khau duoc lam tron, bao hoa va cap nhat trang thai;
//   no tro thanh dau vao v cua khau sau.
//
// Cung diem lam tron va bao hoa voi iir_baseline nen hai
// ban trung tung bit. Do tre: 5*NSEC + 1 clk tu en toi valid.
(* multstyle = "dsp" *)
module iir_folded #(
    parameter NSEC = 2,
    parameter CW   = 20,
    parameter CF   = 18,
    parameter SW   = 26,
    parameter G    = 8,
    parameter AW   = 49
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
    reg signed [SW-1:0] v;                 // dau vao cua khau dang tinh
    reg signed [AW-1:0] acc;
    reg [3:0] sec;                         // khau 0 .. NSEC-1
    reg [2:0] k;                           // phep nhan 0 .. 4
    reg       run;

    // datapath dung chung duy nhat: mux toan hang, ROM he so, bo nhan, bo cong
    reg signed [SW-1:0] opnd;
    always @(*) begin
        case (k)
            3'd0:    opnd = v;
            3'd1:    opnd = x1[sec];
            3'd2:    opnd = x2[sec];
            3'd3:    opnd = y1[sec];
            default: opnd = y2[sec];
        endcase
    end
    wire signed [CW-1:0] coef  = iir_coef(5 * sec + k);
    wire signed [AW-1:0] prod  = coef * opnd;
    wire signed [AW-1:0] acc_n = ((k == 3'd0) ? $signed({AW{1'b0}}) : acc) + prod;
    wire signed [AW-1:0] rnd   = (acc_n + (1 <<< (CF - 1))) >>> CF;
    wire signed [SW-1:0] ysec  = (rnd > SMAX) ? SMAX : (rnd < SMIN) ? SMIN : rnd[SW-1:0];
    wire signed [SW:0]   yr    = ($signed({ysec[SW-1], ysec}) + (1 <<< (G - 1))) >>> G;

    integer i;
    always @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < NSEC; i = i + 1) begin
                x1[i] <= 0; x2[i] <= 0; y1[i] <= 0; y2[i] <= 0;
            end
            v <= 0; acc <= 0; sec <= 0; k <= 0; run <= 1'b0;
            y <= 16'sd0; valid <= 1'b0;
        end else begin
            valid <= 1'b0;
            if (en) begin
                v   <= $signed(x) <<< G;
                sec <= 4'd0;
                k   <= 3'd0;
                run <= 1'b1;
            end else if (run) begin
                acc <= acc_n;
                if (k == 3'd4) begin                       // xong mot khau
                    x2[sec] <= x1[sec];  x1[sec] <= v;
                    y2[sec] <= y1[sec];  y1[sec] <= ysec;
                    v <= ysec;                             // dau vao cua khau sau
                    k <= 3'd0;
                    if (sec == NSEC - 1) begin
                        run <= 1'b0;
                        y <= (yr >  32767) ?  16'sd32767 :
                             (yr < -32768) ? 16'sh8000   : yr[15:0];
                        valid <= 1'b1;
                    end else
                        sec <= sec + 1'b1;
                end else
                    k <= k + 1'b1;
            end
        end
    end
endmodule
