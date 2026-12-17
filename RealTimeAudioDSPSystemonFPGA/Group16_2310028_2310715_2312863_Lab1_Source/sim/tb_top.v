`timescale 1ns/1ps
// System test - the "virtual oscilloscope".
// Drives KEY/SW like a person at the board, lets the WM8731 model decode the
// I2C setup and the I2S stream, and writes every decoded left-channel sample to
// out/top_<scenario>.txt (48 000 samples per second of signal).
module tb_top;
    reg CLOCK_50 = 1'b0;
    always #10 CLOCK_50 = ~CLOCK_50;

    reg  [3:0] KEY = 4'b1111;
    reg  [9:0] SW  = 10'd0;
    wire [9:0] LEDR;
    wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    wire       AUD_XCK, AUD_BCLK, AUD_DACLRCK, AUD_DACDAT, AUD_ADCLRCK;
    wire       FPGA_I2C_SCLK;
    wire       FPGA_I2C_SDAT;
    pullup (FPGA_I2C_SDAT);

    wavegen_top #(.SIM(1)) dut (
        .CLOCK_50(CLOCK_50), .KEY(KEY), .SW(SW), .LEDR(LEDR),
        .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3), .HEX4(HEX4), .HEX5(HEX5),
        .AUD_XCK(AUD_XCK), .AUD_BCLK(AUD_BCLK), .AUD_DACLRCK(AUD_DACLRCK), .AUD_DACDAT(AUD_DACDAT),
        .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_ADCDAT(1'b0),
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT)
    );

    wm8731_model codec (
        .scl(FPGA_I2C_SCLK), .sda(FPGA_I2C_SDAT), .force_nack(1'b0),
        .bclk(AUD_BCLK), .lrck(AUD_DACLRCK), .dacdat(AUD_DACDAT)
    );

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    // ---------------- user actions ----------------
    // SW = {step[1:0], target[2:0], noise type, noise on, waveform[2:0]}
    task set_sw(input [1:0] step, input [2:0] tgt, input ntype, input nen, input [2:0] wave);
        begin
            SW = {step, tgt, ntype, nen, wave};
            repeat (20) @(posedge dut.clk);
        end
    endtask

    // hold a KEY long enough to pass the (simulation-length) debounce, then release
    task press(input integer k);
        begin
            KEY[k] = 1'b0; repeat (300) @(posedge dut.clk);
            KEY[k] = 1'b1; repeat (300) @(posedge dut.clk);
        end
    endtask

    task press_n(input integer k, input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) press(k);
        end
    endtask

    // ---------------- probe ----------------
    integer cap [0:4095];
    integer cap_n, xs;

    task capture(input [8*48-1:0] name, input integer n);
        integer i, fd;
        reg [8*64-1:0] fname;
        begin
            repeat (5) @(codec.left_word);            // let new settings reach the output
            xs = 0;
            for (i = 0; i < n; i = i + 1) begin
                @(codec.left_word);
                if (^codec.last_left === 1'bx) xs = xs + 1;
                cap[i] = $signed(codec.last_left);
            end
            cap_n = n;
            $sformat(fname, "out/top_%0s.txt", name);
            fd = $fopen(fname);
            for (i = 0; i < n; i = i + 1) $fdisplay(fd, "%0d", cap[i]);
            $fclose(fd);
            check(xs == 0, "unknown (X) samples on the I2S line");
        end
    endtask

    // ---------------- measurements on the capture ----------------
    integer zc, pos, vmin, vmax, maxstep, peaks;
    real    rough, duty, f_est;

    task analyze(input [8*48-1:0] name);
        integer i, d, thr;
        begin
            zc = 0; pos = 0; vmin = cap[0]; vmax = cap[0]; maxstep = 0; rough = 0.0;
            for (i = 0; i < cap_n; i = i + 1) begin
                if (cap[i] > 0)    pos  = pos + 1;
                if (cap[i] < vmin) vmin = cap[i];
                if (cap[i] > vmax) vmax = cap[i];
                if (i > 0) begin
                    if ((cap[i-1] < 0) != (cap[i] < 0)) zc = zc + 1;
                    d = cap[i] - cap[i-1]; if (d < 0) d = -d;
                    if (d > maxstep) maxstep = d;
                end
                if (i > 0 && i < cap_n - 1) begin
                    d = cap[i+1] - 2 * cap[i] + cap[i-1]; if (d < 0) d = -d;
                    rough = rough + d;
                end
            end
            rough = rough / (cap_n - 2);
            duty  = 100.0 * pos / cap_n;
            f_est = (zc / 2.0) / (cap_n / 48000.0);
            thr   = vmax * 6 / 10;
            peaks = 0;
            for (i = 1; i < cap_n; i = i + 1) if (cap[i-1] < thr && cap[i] >= thr) peaks = peaks + 1;
            $display("  %0s: %0d samples, zero-cross f ~ %0.0f Hz, min %0d, max %0d, positive %0.1f %%",
                     name, cap_n, f_est, vmin, vmax, duty);
        end
    endtask

    localparam integer FS24     = 32767 * 256;           // +full scale on the I2S line
    localparam integer A12_PEAK = ((32767 * 12) >>> 4) * 256;

    real rough_sine;
    integer t;

    initial begin
        #1000000000;                                      // 1 s of simulated time
        $display("RESULT tb_top FAIL (timeout)");
        $finish;
    end

    initial begin
        $display("=== tb_top (virtual oscilloscope) ===");

        // ---- power-up: PLL lock, reset release, codec configuration ----
        t = 0;
        while (LEDR[0] !== 1'b1 && t < 200000) begin @(posedge CLOCK_50); t = t + 1; end
        check(LEDR[0] == 1'b1, "LEDR0: codec configuration never finished");
        check(LEDR[1] == 1'b0, "LEDR1: codec did not ACK on I2C");
        check(LEDR[4] == 1'b1, "LEDR4: PLL not locked");
        check(codec.n_writes == 12, "codec did not receive 12 register writes");
        check(codec.regs[7] == 9'h00A, "R7 should be I2S, 24-bit, slave");
        check(codec.regs[8] == 9'h001, "R8 should be USB mode 48 kHz");
        check(codec.regs[9] == 9'h001, "R9 ACTIVE not set");
        check(codec.regs[6] == 9'h002, "R6 outputs not powered on at the end");
        check(HEX5 == ~7'h71 && HEX4 == 7'h7F && HEX3 == ~7'h06 && HEX2 == ~7'h3F &&
              HEX1 == ~7'h3F && HEX0 == ~7'h3F, "display should read 'F  1000' at power-up");
        $display("  codec configured: %0d register writes, display reads F 1000", codec.n_writes);

        // ---- 1. default sine 1 kHz ----
        set_sw(2'd0, 3'd0, 1'b0, 1'b0, 3'd0);
        capture("sine_1k", 960); analyze("sine 1 kHz");
        rough_sine = rough;
        check(zc >= 38 && zc <= 42, "sine 1 kHz: wrong frequency");
        check(vmax > A12_PEAK * 0.99 && vmax <= A12_PEAK, "sine 1 kHz: wrong amplitude");
        check(vmin < -A12_PEAK * 0.99, "sine 1 kHz: wrong negative peak");

        // ---- 2. square 1 kHz, 50 % ----
        set_sw(2'd0, 3'd0, 1'b0, 1'b0, 3'd1);
        capture("square_1k", 960); analyze("square 1 kHz 50%");
        // 48 samples per period: the measured duty moves in steps of 1/48 = 2.1 %
        check(duty > 47.0 && duty < 53.0, "square: duty not 50 %");
        check(zc >= 38 && zc <= 42, "square: wrong frequency");

        // ---- 3. duty 25 % : select 'd', press KEY2 five times ----
        set_sw(2'd0, 3'd2, 1'b0, 1'b0, 3'd1);
        press_n(2, 5);
        check(dut.disp_target == 3'd2 && dut.disp_value == 17'd25, "display should show d 25");
        capture("square_1k_duty25", 960); analyze("square 1 kHz 25%");
        check(duty > 22.0 && duty < 28.0, "square: duty not 25 %");

        // ---- 4/5. triangle and sawtooth ----
        set_sw(2'd0, 3'd0, 1'b0, 1'b0, 3'd2);
        capture("triangle_1k", 960); analyze("triangle 1 kHz");
        check(zc >= 38 && zc <= 42, "triangle: wrong frequency");
        set_sw(2'd0, 3'd0, 1'b0, 1'b0, 3'd3);
        capture("sawtooth_1k", 960); analyze("sawtooth 1 kHz");
        check(zc >= 38 && zc <= 42, "sawtooth: wrong frequency");

        // ---- 6. +1000 Hz with step 1000 -> 2 kHz ----
        set_sw(2'd3, 3'd0, 1'b0, 1'b0, 3'd0);
        press(3);
        check(dut.disp_target == 3'd0 && dut.disp_value == 17'd2000, "display should show F 2000");
        capture("sine_2k", 960); analyze("sine 2 kHz");
        check(zc >= 78 && zc <= 82, "sine 2 kHz: wrong frequency");

        // ---- 7. ECG at 100 beats/s: defaults, step 100, KEY2 x9 ----
        set_sw(2'd2, 3'd0, 1'b0, 1'b0, 3'd4);
        press(1);
        press_n(2, 9);
        check(dut.disp_value == 17'd100, "display should show F 100");
        capture("ecg_100", 1440); analyze("ECG 100 Hz");
        check(peaks >= 2 && peaks <= 4, "ECG: expected 3 R peaks in 30 ms");

        // ---- 8. sine 1 kHz + white noise (5 kHz rate, amplitude 4/16) ----
        press(1);
        set_sw(2'd0, 3'd0, 1'b0, 1'b1, 3'd0);
        capture("sine_1k_white", 960); analyze("sine 1 kHz + white noise");
        check(rough > 2.0 * rough_sine, "white noise does not show in the output");

        // ---- 9. sine 1 kHz + 5 kHz tone interferer ----
        set_sw(2'd0, 3'd0, 1'b1, 1'b1, 3'd0);
        capture("sine_1k_tone5k", 960); analyze("sine 1 kHz + 5 kHz tone");
        check(rough > 2.0 * rough_sine, "tone noise does not show in the output");

        // ---- 10. overflow: both at full scale must clip, never wrap ----
        set_sw(2'd0, 3'd1, 1'b1, 1'b1, 3'd0);   // edit amplitude: 12 -> 16
        press_n(3, 4);
        set_sw(2'd0, 3'd3, 1'b1, 1'b1, 3'd0);   // edit noise amplitude: 4 -> 16
        press_n(3, 12);
        check(dut.disp_target == 3'd3 && dut.disp_value == 17'd16, "display should show n 16");
        capture("saturation", 960); analyze("full scale sine + full scale tone");
        check(vmax == FS24 && vmin == -32768 * 256, "overflowing sum did not clip at full scale");
        check(maxstep < 12000000, "sample jump too large: the sum wrapped around");

        if (errors == 0) $display("RESULT tb_top PASS (%0d checks)", checks);
        else             $display("RESULT tb_top FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
