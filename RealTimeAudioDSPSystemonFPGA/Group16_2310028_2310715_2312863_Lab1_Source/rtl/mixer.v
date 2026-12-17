// Nhan song va nhieu theo bien do, cong lai roi bao hoa ket qua.
// amp / namp la he so theo buoc 1/16: 0 = tat, 16 = giu nguyen.
// Bao hoa: tong vuot gioi han thi giu o toan thang, thay vi quay vong sang
// dau nguoc lai (tren may hien song se thay gai nhay tu dinh xuong day).
module mixer (
    input  wire               clk,
    input  wire signed [15:0] wave,   // mau song co dau
    input  wire signed [15:0] noise,   // mau nhieu co dau
    input  wire        [4:0]  amp,   // bien do song 0..16
    input  wire        [4:0]  namp,   // bien do nhieu 0..16
    input  wire               noise_en,   // SW[3]: 1 = cong nhieu
    output reg         [23:0] sample,     // mau 24 bit bu hai gui codec
    output reg                clipped     // = 1 khi mau bi cat o toan thang
);
    // amp khong dau: them bit 0 roi $signed() de ca phep nhan duoc tinh co dau
    // (tron so co dau voi khong dau thi Verilog tinh ca bieu thuc theo kieu khong dau)
    wire signed [21:0] w_scaled = wave  * $signed({1'b0, amp});
    wire signed [21:0] n_scaled = noise * $signed({1'b0, namp});
    wire signed [22:0] sum      = w_scaled + (noise_en ? n_scaled : 22'sd0);   // cong nhieu khi noise_en = 1
    wire signed [22:0] sum_sh   = sum >>> 4;          // chia 16 giu dau; |sum_sh| <= 65536 nen vua 19 bit
    wire signed [18:0] sum_div  = sum_sh[18:0];

    // Gioi han cua so 16 bit co dau
    localparam signed [18:0] MAXV = 19'sd32767;
    localparam signed [18:0] MINV = -19'sd32768;

    wire over  = (sum_div > MAXV);   // vuot tren
    wire under = (sum_div < MINV);   // vuot duoi
    wire [15:0] sat = over  ? 16'h7FFF :   // bao hoa: giu o 0x7FFF / 0x8000
                      under ? 16'h8000 :
                              sum_div[15:0];

    always @(posedge clk) begin
        sample  <= {sat, 8'h00};   // them 8 bit 0 phia sau -> 24 bit cho codec
        clipped <= over | under;
    end
endmodule
