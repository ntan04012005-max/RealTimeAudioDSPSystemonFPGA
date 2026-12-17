`timescale 1ns/1ps
// Noise generator test.
//  white @ 24 kHz : mean ~0, standard deviation of a uniform signal (~18 918)
//  white @ 1 kHz  : the value changes ~1000 times per second
//  tone  @ 3 kHz  : zero crossings match a 3 kHz sine
// A sample tick every 50 clk stands in for 48 kHz (frequencies are per tick).
module tb_noise;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg         rst_n = 1'b0;
    reg         tick  = 1'b0;
    reg  [31:0] ninc  = 32'd0;
    reg         ntype = 1'b0;
    wire signed [15:0] noise;

    noise_gen dut (.clk(clk), .rst_n(rst_n), .tick(tick), .noise_inc(ninc),
                   .noise_type(ntype), .noise(noise));

    integer tcnt = 0;
    always @(posedge clk) begin
        tick <= (tcnt == 49);
        tcnt <= (tcnt == 49) ? 0 : tcnt + 1;
    end

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    localparam N = 8192;
    integer buf_ [0:N-1];

    // reset, then grab N samples, each read just before the next tick
    task capture(input integer f_hz, input t);
        integer n;
        begin
            ninc = f_hz * 89478; ntype = t;
            @(negedge clk) rst_n = 1'b0;
            repeat (3) @(negedge clk);
            rst_n = 1'b1;
            for (n = 0; n < N; n = n + 1) begin
                @(posedge clk); while (tcnt != 48) @(posedge clk);
                #1 buf_[n] = noise;
            end
        end
    endtask

    task dump(input [8*40-1:0] fname);
        integer fd, n;
        begin
            fd = $fopen(fname);
            for (n = 0; n < N; n = n + 1) $fdisplay(fd, "%0d", buf_[n]);
            $fclose(fd);
        end
    endtask

    integer n, changes, zc;
    real mean, var_, sd;

    initial begin
        $display("=== tb_noise ===");

        // ---- white noise, fast update ----
        capture(24000, 1'b0);
        mean = 0.0; var_ = 0.0;
        for (n = 0; n < N; n = n + 1) mean = mean + buf_[n];
        mean = mean / N;
        for (n = 0; n < N; n = n + 1) var_ = var_ + (buf_[n] - mean) * (buf_[n] - mean);
        sd = $sqrt(var_ / N);
        $display("  white 24 kHz: mean %0.1f, std %0.1f (uniform ideal 18918)", mean, sd);
        check(mean > -1500.0 && mean < 1500.0, "white noise mean not near 0");
        check(sd > 17000.0 && sd < 20800.0,   "white noise std not uniform-like");
        dump("out/noise_white_24k.txt");

        // ---- white noise, slow update: count value changes ----
        capture(1000, 1'b0);
        changes = 0;
        for (n = 1; n < N; n = n + 1) if (buf_[n] != buf_[n-1]) changes = changes + 1;
        $display("  white 1 kHz: %0d changes in %0d samples (ideal %0.1f)", changes, N, N * 1000.0 / 48000.0);
        check(changes >= 165 && changes <= 176, "white noise hold rate wrong");
        dump("out/noise_white_1k.txt");

        // ---- tone interferer ----
        capture(3000, 1'b1);
        zc = 0;
        for (n = 1; n < N; n = n + 1)
            if ((buf_[n-1] < 0 && buf_[n] >= 0) || (buf_[n-1] >= 0 && buf_[n] < 0)) zc = zc + 1;
        $display("  tone 3 kHz: %0d zero crossings (ideal %0d)", zc, 2 * 3000 * N / 48000);
        check(zc >= 1020 && zc <= 1028, "tone frequency wrong");
        dump("out/noise_tone_3k.txt");

        if (errors == 0) $display("RESULT tb_noise PASS (%0d checks)", checks);
        else             $display("RESULT tb_noise FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
