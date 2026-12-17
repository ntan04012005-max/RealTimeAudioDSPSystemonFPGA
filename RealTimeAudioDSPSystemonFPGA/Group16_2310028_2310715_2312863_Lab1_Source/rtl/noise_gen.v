// Nguon nhieu, chinh duoc bien do (o mixer) va tan so (o day).
//   noise_type 0: nhieu trang, lay mot gia tri ngau nhien moi moi khi NCO nhieu
//                 quay het mot vong, nen `noise_inc` quyet dinh nhieu doi nhanh hay cham.
//   noise_type 1: nhieu tone, mot song sine o tan so cua NCO nhieu. Chi co mot
//                 tan so nen de loc bo nhat o Lab 2.
module noise_gen (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               tick,         // xung nhip mau 48 kHz
    input  wire        [31:0] noise_inc,   // buoc pha NCO nhieu = tan so nhieu * 89478
    input  wire               noise_type,   // SW[4]: 0 nhieu trang, 1 nhieu tone
    output reg  signed [15:0] noise   // mau nhieu 16 bit co dau
);
    wire [31:0] nphase;
    wire        nwrap;
    // NCO rieng cho nhieu: nphase la pha nhieu, nwrap bao het mot vong
    nco u_nco (.clk(clk), .rst_n(rst_n), .en(tick), .inc(noise_inc), .phase(nphase), .wrap(nwrap));

    // LFSR Galois 32 bit, da thuc x^32 + x^22 + x^2 + x + 1 (do dai cuc dai, chu ky 2^32 - 1).
    // LFSR chay tu do moi clk, nen hai gia tri lay ra cach nhau hang tram lan dich
    // va gan nhu khong lien quan nhau.
    reg [31:0] lfsr;
    always @(posedge clk) begin
        if (!rst_n) lfsr <= 32'hACE1_2468;   // gia tri khoi dau khac 0 (bang 0 thi LFSR ket o 0)
        else        lfsr <= lfsr[0] ? ((lfsr >> 1) ^ 32'h8020_0003) : (lfsr >> 1);   // dich phai; bit roi ra = 1 thi XOR mat na
    end

    // Nhieu trang: chup 16 bit LFSR moi khi NCO nhieu het vong, giu den lan sau
    reg signed [15:0] held;
    always @(posedge clk) begin
        if (!rst_n)     held <= 16'sd0;
        else if (nwrap) held <= lfsr[15:0];
    end

    // Nhieu tone: tra bang sine theo 10 bit cao cua pha nhieu
    wire signed [15:0] tone_q;
    sine_rom u_tone (.clk(clk), .addr(nphase[31:22]), .q(tone_q));

    always @(posedge clk) begin
        if (!rst_n) noise <= 16'sd0;
        else        noise <= noise_type ? tone_q : held;   // chon loai nhieu
    end
endmodule
