`timescale 1ns/1ps
// I2S test: random samples go in, the WM8731 model decodes the serial stream,
// and every decoded left/right word must equal what was sent. Also checks the
// frame timing: LRCK period 250 clk (48 kHz) and 25 BCLK per channel.
module tb_i2s_tx;
    reg clk = 1'b0;
    always #41.6667 clk = ~clk;          // 12 MHz

    reg         rst_n = 1'b0;
    reg  [23:0] sample_l, sample_r;
    wire        bclk, lrck, dacdat, sample_req;

    i2s_tx dut (.clk(clk), .rst_n(rst_n), .sample_l(sample_l), .sample_r(sample_r),
                .bclk(bclk), .lrck(lrck), .dacdat(dacdat), .sample_req(sample_req));

    wire sda_unused;
    pullup (sda_unused);
    wm8731_model codec (.scl(1'b1), .sda(sda_unused), .force_nack(1'b0),
                        .bclk(bclk), .lrck(lrck), .dacdat(dacdat));

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    // A new random sample after every request; the value present at a frame
    // start is the one transmitted during that frame.
    reg [23:0] cur_l, cur_r;
    integer    n_frames = 0;

    always @(posedge clk) if (rst_n && sample_req) begin
        sample_l <= $random;
        sample_r <= $random;
    end
    always @(posedge clk) if (rst_n && dut.frame_start) begin
        cur_l    = sample_l;
        cur_r    = sample_r;
        n_frames = n_frames + 1;
    end

    // both words of a frame finish decoding before the next frame starts
    integer mism = 0;
    always @(codec.left_word)  if (codec.last_left  !== cur_l) mism = mism + 1;
    always @(codec.right_word) if (codec.last_right !== cur_r) mism = mism + 1;

    // timing measurements
    integer clk_cnt = 0, lr_rise_at = -1, lr_period = 0, bclk_in_half = 0, bad_bclk = 0;
    reg lrck_d = 1'b0;
    always @(posedge clk) begin
        clk_cnt = clk_cnt + 1;
        lrck_d <= lrck;
        if (lrck && !lrck_d) begin
            if (lr_rise_at >= 0) lr_period = clk_cnt - lr_rise_at;
            lr_rise_at = clk_cnt;
        end
    end
    always @(posedge bclk) bclk_in_half = bclk_in_half + 1;
    always @(lrck) begin
        if (rst_n && codec.n_left > 2 && bclk_in_half != 25) bad_bclk = bad_bclk + 1;
        bclk_in_half = 0;
    end

    initial begin
        $display("=== tb_i2s_tx ===");
        sample_l = 24'h123456; sample_r = 24'hABCDEF;
        repeat (5) @(posedge clk);
        @(negedge clk) rst_n = 1'b1;
        wait (codec.n_left >= 300 && codec.n_right >= 300);
        repeat (10) @(posedge clk);

        $display("  %0d frames sent, %0d left / %0d right words decoded, %0d mismatches",
                 n_frames, codec.n_left, codec.n_right, mism);
        $display("  LRCK period = %0d clk -> fs = %0.1f Hz, BCLK per channel errors = %0d",
                 lr_period, 12.0e6 / lr_period, bad_bclk);
        check(codec.n_left >= n_frames - 2, "the codec model missed frames");
        check(mism == 0,         "decoded words differ from sent samples");
        check(lr_period == 250,  "frame is not 250 clk (fs != 48 kHz)");
        check(bad_bclk == 0,     "a channel did not have 25 BCLK periods");

        if (errors == 0) $display("RESULT tb_i2s_tx PASS (%0d checks)", checks);
        else             $display("RESULT tb_i2s_tx FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
