// Nguon nhieu chinh duoc bien do (trong bo tron) va tan so (o day).
//   noise_type 0: nhieu trang, lay gia tri ngau nhien moi moi khi NCO nhieu
//                 tran, nen `noise_inc` quyet dinh nhieu thay doi nhanh hay cham.
//   noise_type 1: nhieu tone, mot song sine o tan so cua NCO nhieu. Mot tan so
//                 co dinh da biet la de loc nhat trong Lab 2.
module noise_gen (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               tick,         // xung lay mau 48 kHz
    input  wire        [31:0] noise_inc,
    input  wire               noise_type,
    output reg  signed [15:0] noise
);
    wire [31:0] nphase;
    wire        nwrap;
    nco u_nco (.clk(clk), .rst_n(rst_n), .en(tick), .inc(noise_inc), .phase(nphase), .wrap(nwrap));

    // LFSR Galois 32 bit, x^32 + x^22 + x^2 + x + 1 (do dai cuc dai, chu ky 2^32 - 1).
    // No chay tu do moi clk, nen hai gia tri duoc giu cach nhau hang tram lan dich
    // va do do khong tuong quan.
    reg [31:0] lfsr;
    always @(posedge clk) begin
        if (!rst_n) lfsr <= 32'hACE1_2468;
        else        lfsr <= lfsr[0] ? ((lfsr >> 1) ^ 32'h8020_0003) : (lfsr >> 1);
    end

    reg signed [15:0] held;
    always @(posedge clk) begin
        if (!rst_n)     held <= 16'sd0;
        else if (nwrap) held <= lfsr[15:0];
    end

    wire signed [15:0] tone_q;
    sine_rom u_tone (.clk(clk), .addr(nphase[31:22]), .q(tone_q));

    always @(posedge clk) begin
        if (!rst_n) noise <= 16'sd0;
        else        noise <= noise_type ? tone_q : held;
    end
endmodule
