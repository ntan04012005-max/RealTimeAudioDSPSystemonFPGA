// Nhan bien do song va nhieu, cong lai va bao hoa ket qua.
// amp / namp la he so khuech dai buoc 1/16: 0 = tat, 16 = giu nguyen.
// Bao hoa cat tong bi tran ve gia tri toan thang thay vi de no quay vong
// sang dau nguoc lai (se thanh gai nhon tren may hien song).
module mixer (
    input  wire               clk,
    input  wire signed [15:0] wave,
    input  wire signed [15:0] noise,
    input  wire        [4:0]  amp,
    input  wire        [4:0]  namp,
    input  wire               noise_en,
    output reg         [23:0] sample,     // so bu 2 24 bit gui codec
    output reg                clipped     // muc cao voi cac mau cham toan thang
);
    wire signed [21:0] w_scaled = wave  * $signed({1'b0, amp});
    wire signed [21:0] n_scaled = noise * $signed({1'b0, namp});
    wire signed [22:0] sum      = w_scaled + (noise_en ? n_scaled : 22'sd0);
    wire signed [22:0] sum_sh   = sum >>> 4;          // |sum_sh| <= 65536: vua trong 19 bit
    wire signed [18:0] sum_div  = sum_sh[18:0];

    localparam signed [18:0] MAXV = 19'sd32767;
    localparam signed [18:0] MINV = -19'sd32768;

    wire over  = (sum_div > MAXV);
    wire under = (sum_div < MINV);
    wire [15:0] sat = over  ? 16'h7FFF :
                      under ? 16'h8000 :
                              sum_div[15:0];

    always @(posedge clk) begin
        sample  <= {sat, 8'h00};
        clipped <= over | under;
    end
endmodule
