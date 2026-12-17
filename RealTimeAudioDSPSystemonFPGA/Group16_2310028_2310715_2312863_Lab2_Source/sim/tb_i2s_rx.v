`timescale 1ns/1ps
// Kiem tra rieng i2s_rx: i2s_tx tao BCLK/LRCK nhu thiet ke that, mot
// ADC hanh vi (mo hinh codec) day cac tu 24 bit da biet ra ADCDAT
// (I2S: mot bit tre sau moi lan LRCK doi, bit cao truoc, doi o canh xuong BCLK).
// Tu kenh trai: 0x5FFF00, 0xA00100, 0x123400; tu kenh phai: 0x0F0F00.
module tb_i2s_rx;
    reg clk = 1'b0;
    always #41.667 clk = ~clk;                 // 12 MHz
    reg rst_n = 1'b0;
    wire bclk, lrck, dacdat, tick;
    i2s_tx u_tx (.clk(clk), .rst_n(rst_n), .sample_l(24'd0), .sample_r(24'd0),
                 .bclk(bclk), .lrck(lrck), .dacdat(dacdat), .sample_req(tick));
    reg  adcdat = 1'b0;
    wire signed [23:0] left, right;
    wire valid_l;
    i2s_rx u_rx (.clk(clk), .rst_n(rst_n), .bclk(bclk), .lrck(lrck), .adcdat(adcdat),
                 .left(left), .right(right), .valid_l(valid_l));

    reg [23:0] lw [0:2];
    reg [23:0] word = 24'd0;
    integer frame = 0, bitn = 99, errors = 0, got = 0;
    reg lr_prev = 1'b0;
    initial begin lw[0] = 24'h5FFF00; lw[1] = 24'hA00100; lw[2] = 24'h123400; end

    always @(negedge bclk) begin
        if (lrck !== lr_prev) begin            // LRCK vua doi: bit tre, nap tu ke tiep
            lr_prev = lrck; bitn = 0; adcdat <= 1'b0;
            if (lrck == 1'b0) begin word = lw[frame % 3]; frame = frame + 1; end
            else word = 24'h0F0F00;
        end else if (bitn < 24) begin
            adcdat <= word[23 - bitn]; bitn = bitn + 1;
        end else adcdat <= 1'b0;
    end

    always @(posedge clk) if (valid_l) begin
        if (left !== $signed(lw[got % 3])) begin errors = errors + 1;
            $display("  left %h expected %h", left, lw[got % 3]); end
        got = got + 1;
    end

    initial begin
        repeat (5) @(posedge clk); rst_n = 1'b1;
        wait (got == 6);
        repeat (300) @(posedge clk);
        $display("left words received %0d, errors %0d, last right %h", got, errors, right);
        if (errors == 0 && right == 24'h0F0F00) $display("RESULT tb_i2s_rx PASS");
        else $display("RESULT tb_i2s_rx FAIL");
        $stop;
    end
endmodule
