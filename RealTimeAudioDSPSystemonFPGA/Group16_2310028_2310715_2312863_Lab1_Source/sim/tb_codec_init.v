`timescale 1ns/1ps
// Codec setup test: the WM8731 model decodes the I2C traffic. All 12 register
// writes must arrive in order with the right values and every byte must be
// ACKed. A second run makes the model refuse to ACK: nack_seen must light up.
module tb_codec_init;
    reg clk = 1'b0;
    always #41.6667 clk = ~clk;          // 12 MHz

    reg  rst_n = 1'b0;
    reg  force_nack = 1'b0;
    wire done, nack_seen, scl_low, sda_low;
    wire scl = ~scl_low;
    wire sda;
    assign sda = sda_low ? 1'b0 : 1'bz;
    pullup (sda);

    codec_init #(.I2C_DIV(4), .INIT_DELAY(24'd50)) dut (
        .clk(clk), .rst_n(rst_n), .done(done), .nack_seen(nack_seen),
        .scl_low(scl_low), .sda_low(sda_low), .sda_in(sda));

    wm8731_model codec (.scl(scl), .sda(sda), .force_nack(force_nack),
                        .bclk(1'b0), .lrck(1'b0), .dacdat(1'b0));

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    reg [15:0] expected [0:11];
    integer i, t;

    initial begin
        $display("=== tb_codec_init ===");
        expected[0]  = {7'h0F, 9'h000};
        expected[1]  = {7'h06, 9'h012};
        expected[2]  = {7'h00, 9'h017};
        expected[3]  = {7'h01, 9'h017};
        expected[4]  = {7'h02, 9'h079};
        expected[5]  = {7'h03, 9'h079};
        expected[6]  = {7'h04, 9'h012};
        expected[7]  = {7'h05, 9'h000};
        expected[8]  = {7'h07, 9'h00A};
        expected[9]  = {7'h08, 9'h001};
        expected[10] = {7'h09, 9'h001};
        expected[11] = {7'h06, 9'h002};

        // ---- normal run ----
        repeat (5) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        t = 0;
        while (!done && t < 200000) begin @(posedge clk); t = t + 1; end
        check(done == 1'b1, "configuration never finished");
        check(nack_seen == 1'b0, "unexpected NACK");
        check(codec.n_writes == 12, "codec did not receive 12 register writes");
        for (i = 0; i < 12; i = i + 1)
            check(codec.write_log[i] == expected[i], "register write content/order wrong");
        $display("  %0d writes decoded, nack_seen=%b, finished after %0d clk", codec.n_writes, nack_seen, t);

        // ---- codec not answering ----
        rst_n = 1'b0; force_nack = 1'b1;
        repeat (5) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        t = 0;
        while (!done && t < 200000) begin @(posedge clk); t = t + 1; end
        check(done == 1'b1, "configuration never finished in NACK test");
        check(nack_seen == 1'b1, "missing NACK was not reported");
        $display("  NACK test: nack_seen=%b", nack_seen);

        if (errors == 0) $display("RESULT tb_codec_init PASS (%0d checks)", checks);
        else             $display("RESULT tb_codec_init FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
