// Bo tich luy pha 32 bit (NCO).
// Moi xung `en` tang pha them `inc`, nen f_out = inc * f_en / 2^32.
// Voi f_en = 48 kHz, do phan giai tan so khoang 11 uHz.
module nco #(
    parameter W = 32
)(
    input  wire         clk,
    input  wire         rst_n,
    input  wire         en,
    input  wire [W-1:0] inc,
    output reg  [W-1:0] phase,
    output reg          wrap     // xung 1 clk khi pha tran (het mot chu ky)
);
    wire [W:0] sum = {1'b0, phase} + {1'b0, inc};

    always @(posedge clk) begin
        if (!rst_n) begin
            phase <= {W{1'b0}};
            wrap  <= 1'b0;
        end else begin
            wrap <= 1'b0;
            if (en) begin
                phase <= sum[W-1:0];
                wrap  <= sum[W];
            end
        end
    end
endmodule
