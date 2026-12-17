// Bo tich luy pha 32 bit (NCO - Numerically Controlled Oscillator).
// Moi xung `en` cong them `inc` vao thanh ghi pha, nen f_ra = inc * f_en / 2^32.
// Voi f_en = 48 kHz, do phan giai tan so khoang 11 uHz (48000 / 2^32).
module nco #(
    parameter W = 32   // do rong thanh ghi pha (bit)
)(
    input  wire         clk,   // xung nhip he thong 12 MHz
    input  wire         rst_n,   // reset tich cuc muc thap
    input  wire         en,   // xung 1 clk moi mau (48 kHz)
    input  wire [W-1:0] inc,   // buoc pha = f * 89478
    output reg  [W-1:0] phase,   // pha hien tai: 0 .. 2^32-1 ung voi 0 .. 1 vong
    output reg          wrap     // xung 1 clk khi pha tran = vua het mot chu ky
);
    // Cong 33 bit: them bit 0 phia truoc de bit thu 33 (sum[W]) chinh la bit tran
    wire [W:0] sum = {1'b0, phase} + {1'b0, inc};

    always @(posedge clk) begin
        if (!rst_n) begin
            phase <= {W{1'b0}};   // reset: pha ve 0
            wrap  <= 1'b0;
        end else begin
            wrap <= 1'b0;   // mac dinh wrap = 0, chi len 1 o nhip co tran
            if (en) begin   // chi cong khi co xung en
                phase <= sum[W-1:0];   // giu 32 bit thap: tu bo phan tran = quay vong
                wrap  <= sum[W];   // bit thu 33 = 1 khi pha + inc >= 2^32
            end
        end
    end
endmodule
