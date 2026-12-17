// Khoi truyen I2S cho WM8731 o che do slave (FPGA tao BCLK va LRCK).
//
// clk = MCLK = 12 MHz. Mot khung (mot mau stereo) = 250 clk, nen fs = 48 kHz,
// dung yeu cau cua codec o USB mode (MCLK = 250 * fs).
// Moi kenh = 25 o bit, moi o 5 clk: 1 o tre (chuan I2S) + 24 bit du lieu,
// bit cao nhat (MSB) di truoc. Trong moi o, BCLK thap 2 clk roi cao 3 clk:
//   - LRCK va DACDAT doi cung luc BCLK di xuong (dau o),
//   - codec doc DACDAT o canh len cua BCLK, 2 clk sau.
// LRCK thap = kenh trai, cao = kenh phai.
module i2s_tx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [23:0] sample_l,   // mau kenh trai
    input  wire [23:0] sample_r,   // mau kenh phai
    output reg         bclk,   // nhip bit 2.4 MHz
    output reg         lrck,   // chon kenh, 48 kHz
    output reg         dacdat,   // bit du lieu
    output reg         sample_req    // xung 1 clk moi khung: bao loi tinh mau tiep theo
);
    reg [2:0]  ph;      // nhip trong mot o bit, 0..4
    reg [4:0]  slot;    // o bit trong mot kenh, 0..24
    reg        ch;      // 0 trai, 1 phai
    reg [23:0] word_l, word_r;   // tu du lieu da chup cua hai kenh

    wire frame_start = (ph == 3'd0) && (slot == 5'd0) && !ch;   // = 1 dung 1 clk o dau moi khung

    // Ba bo dem long nhau: ph (0..4) -> slot (0..24) -> ch (0/1); 5 x 25 x 2 = 250 clk
    always @(posedge clk) begin
        if (!rst_n) begin
            ph <= 3'd0; slot <= 5'd0; ch <= 1'b0;
        end else if (ph == 3'd4) begin
            ph <= 3'd0;
            if (slot == 5'd24) begin
                slot <= 5'd0;
                ch   <= ~ch;
            end else
                slot <= slot + 1'b1;
        end else
            ph <= ph + 1'b1;
    end

    // Chup mau cua ca hai kenh o dau khung, nen mau ma loi xu ly tinh trong
    // khung truoc duoc gui di nguyen ven.
    always @(posedge clk) begin
        if (!rst_n) begin
            word_l <= 24'd0;
            word_r <= 24'd0;
        end else if (frame_start) begin
            word_l <= sample_l;
            word_r <= sample_r;
        end
    end

    wire [23:0] word    = ch ? word_r : word_l;   // tu cua kenh dang gui
    wire        bit_now = (slot == 5'd0) ? 1'b0 : word[5'd24 - slot];   // o 0: bit tre; o 1..24: bit 23..0

    // Moi dau ra di qua cung mot tang thanh ghi, nen thoi gian giua chung luon chinh xac.
    always @(posedge clk) begin
        if (!rst_n) begin
            bclk <= 1'b1; lrck <= 1'b0; dacdat <= 1'b0; sample_req <= 1'b0;
        end else begin
            bclk       <= (ph >= 3'd2);   // thap o nhip 0,1; cao o nhip 2,3,4 -> 12 MHz / 5 = 2.4 MHz
            lrck       <= ch;   // LRCK = kenh dang gui
            dacdat     <= bit_now;   // bit cua o hien tai
            sample_req <= frame_start;   // tick 48 kHz cho ca he thong
        end
    end
endmodule
