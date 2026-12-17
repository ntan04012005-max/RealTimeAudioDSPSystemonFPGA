// Khoi phat I2S cho WM8731 o che do slave (FPGA tao BCLK va LRCK).
//
// clk = MCLK = 12 MHz. Mot khung (mot mau stereo) = 250 clk, nen fs = 48 kHz,
// dung voi codec o che do USB (MCLK = 250 * fs).
// Moi kenh = 25 o bit, moi o 5 clk: 1 o tre (chuan I2S) + 24 bit du lieu,
// bit cao nhat truoc. Trong moi o, BCLK thap 2 clk va cao 3 clk:
//   - LRCK va DACDAT doi cung luc voi canh xuong BCLK (dau o),
//   - codec doc DACDAT o canh len BCLK, 2 clk sau do.
// LRCK thap = kenh trai, cao = kenh phai.
module i2s_tx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [23:0] sample_l,
    input  wire [23:0] sample_r,
    output reg         bclk,
    output reg         lrck,
    output reg         dacdat,
    output reg         sample_req    // xung 1 clk moi khung: yeu cau tinh mau ke tiep
);
    reg [2:0]  ph;      // clk trong mot o bit, 0..4
    reg [4:0]  slot;    // o bit trong mot kenh, 0..24
    reg        ch;      // 0 trai, 1 phai
    reg [23:0] word_l, word_r;

    wire frame_start = (ph == 3'd0) && (slot == 5'd0) && !ch;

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

    // Tu cua ca hai kenh duoc chot o dau khung, nen mau
    // ma loi xu ly tinh trong khung truoc duoc gui nguyen ven.
    always @(posedge clk) begin
        if (!rst_n) begin
            word_l <= 24'd0;
            word_r <= 24'd0;
        end else if (frame_start) begin
            word_l <= sample_l;
            word_r <= sample_r;
        end
    end

    wire [23:0] word    = ch ? word_r : word_l;
    wire        bit_now = (slot == 5'd0) ? 1'b0 : word[5'd24 - slot];

    // Moi ngo ra lay tu cung mot tang thanh ghi, nen dinh thoi giua chung chinh xac.
    always @(posedge clk) begin
        if (!rst_n) begin
            bclk <= 1'b1; lrck <= 1'b0; dacdat <= 1'b0; sample_req <= 1'b0;
        end else begin
            bclk       <= (ph >= 3'd2);
            lrck       <= ch;
            dacdat     <= bit_now;
            sample_req <= frame_start;
        end
    end
endmodule
