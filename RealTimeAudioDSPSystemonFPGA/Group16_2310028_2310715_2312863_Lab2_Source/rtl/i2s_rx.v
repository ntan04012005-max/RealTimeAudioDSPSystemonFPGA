// Khoi thu I2S cho ADC cua WM8731 (Line-in). Codec la slave: dung BCLK va
// LRCK do i2s_tx tao, va day ADCDAT ra o canh xuong BCLK,
// bit cao nhat truoc, mot bit tre sau moi lan LRCK doi (chuan I2S, 24 bit).
//
// BCLK va LRCK la thanh ghi cua chinh thiet ke nay (cung mien 12 MHz), nen
// canh len BCLK duoc phat hien truc tiep. ADCDAT den tu chan ngoai: no di
// qua hai flip-flop va duoc lay mau hai clk sau canh len, tuc
// giua khoang BCLK cao, xa canh xuong la luc du lieu thay doi.
module i2s_rx (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               bclk,
    input  wire               lrck,
    input  wire               adcdat,
    output reg  signed [23:0] left,
    output reg  signed [23:0] right,
    output reg                valid_l      // xung 1 clk khi co tu kenh trai moi
);
    reg ad1, ad2;
    reg bclk_d;
    reg [1:0] rise_d;
    reg lr_at, lr_last;
    reg [4:0] nbits;
    reg [23:0] sh;

    always @(posedge clk) begin
        ad1    <= adcdat;
        ad2    <= ad1;
        bclk_d <= bclk;
        rise_d <= {rise_d[0], bclk & ~bclk_d};
        if (bclk & ~bclk_d) lr_at <= lrck;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            left <= 24'sd0; right <= 24'sd0; valid_l <= 1'b0;
            lr_last <= 1'b0; nbits <= 5'd31; sh <= 24'd0;
        end else begin
            valid_l <= 1'b0;
            if (rise_d[1]) begin
                if (lr_at != lr_last) begin            // canh len dau tien sau khi LRCK doi: bit tre
                    lr_last <= lr_at;
                    nbits   <= 5'd0;
                end else if (nbits < 5'd24) begin       // 24 bit du lieu, bit cao nhat truoc
                    sh    <= {sh[22:0], ad2};
                    nbits <= nbits + 1'b1;
                    if (nbits == 5'd23) begin
                        if (!lr_at) begin left <= {sh[22:0], ad2}; valid_l <= 1'b1; end
                        else              right <= {sh[22:0], ad2};
                    end
                end
            end
        end
    end
endmodule
