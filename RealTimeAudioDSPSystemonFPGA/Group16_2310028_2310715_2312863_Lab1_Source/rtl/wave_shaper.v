// Doi pha cua NCO thanh mot mau cua dang song dang chon.
//   sel: 0 sine, 1 vuong, 2 tam giac, 3 rang cua, 4 ECG, 5..7 tat (ra 0)
// Moi dang song deu co dau (bu hai) 16 bit, doi xung quanh 0. Do tre: 2 clk.
module wave_shaper (
    input  wire               clk,
    input  wire        [31:0] phase,   // pha 32 bit tu NCO
    input  wire        [2:0]  sel,   // chon song (SW[2:0])
    input  wire        [6:0]  duty_pct,   // chi dung cho song vuong, 1..99 %
    output reg  signed [15:0] wave   // mau song ra, -32767 .. +32767
);
    localparam signed [15:0] POS_FS = 16'sh7FFF;   // muc cao nhat +32767
    localparam signed [15:0] NEG_FS = 16'sh8001;   // -32767, doi xung voi POS_FS (khong dung -32768)

    // Tra bang (tre 1 clk); 10 bit cao cua pha la dia chi bang 1024 o
    wire signed [15:0] sine_q, ecg_q;
    sine_rom u_sine (.clk(clk), .addr(phase[31:22]), .q(sine_q));   // bang sine 1024 o
    ecg_rom  u_ecg  (.clk(clk), .addr(phase[31:22]), .q(ecg_q));   // bang ECG 1024 o

    // Vuong, tam giac, rang cua tinh truc tiep tu cac bit pha, roi qua
    // 1 tang thanh ghi de tre bang dau ra cua ROM.
    wire [16:0] duty_thr = duty_pct * 10'd655;              // nguong = duty * 655 (1 % cua 2^16 ~ 655.36)
    wire [15:0] tri_u    = phase[31] ? ~phase[30:15] : phase[30:15];   // nua dau lay nguyen, nua sau dao bit (65535 - x)

    reg signed [15:0] sq_r, tri_r, saw_r;
    reg        [2:0]  sel_r;
    always @(posedge clk) begin
        sq_r  <= ({1'b0, phase[31:16]} < duty_thr) ? POS_FS : NEG_FS;   // pha < nguong -> muc cao, nguoc lai muc thap
        tri_r <= {~tri_u[15], tri_u[14:0]};    // lat bit cao nhat: khong dau -> co dau (tru 32768)
        saw_r <= {~phase[31], phase[30:16]};   // rang cua: lat bit cao nhat cua phase[31:16]
        sel_r <= sel;   // tre sel 1 clk cho khop voi cac song
    end

    // Chon song ra theo sel_r
    always @(posedge clk) begin
        case (sel_r)
            3'd0:    wave <= sine_q;
            3'd1:    wave <= sq_r;
            3'd2:    wave <= tri_r;
            3'd3:    wave <= saw_r;
            3'd4:    wave <= ecg_q;
            default: wave <= 16'sd0;   // 5..7: tat
        endcase
    end
endmodule
