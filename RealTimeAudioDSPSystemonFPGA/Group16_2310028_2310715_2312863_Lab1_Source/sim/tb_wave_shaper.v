`timescale 1ns/1ps
// Waveform shaper test: walk the phase through one full cycle for every
// waveform, check key points, and measure the square-wave duty cycle.
module tb_wave_shaper;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg  [31:0] phase = 32'd0;
    reg  [2:0]  sel   = 3'd0;
    reg  [6:0]  duty  = 7'd50;
    wire signed [15:0] wave;

    wave_shaper dut (.clk(clk), .phase(phase), .sel(sel), .duty_pct(duty), .wave(wave));

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    // apply a phase and read the output after the 2-clk pipeline
    task read_at(input [31:0] ph, output integer v);
        begin
            @(negedge clk) phase = ph;
            repeat (3) @(posedge clk);
            #1 v = wave;
        end
    endtask

    integer s_sine [0:1023];
    integer s_tri  [0:1023];
    integer s_saw  [0:1023];
    integer s_ecg  [0:1023];
    integer s_sq   [0:1023];

    integer i, v, fd, d, highs, imax, vmax, mono_ok;
    integer duties [0:4];

    initial begin
        $display("=== tb_wave_shaper ===");
        duties[0] = 10; duties[1] = 25; duties[2] = 50; duties[3] = 75; duties[4] = 90;

        // ---- one full cycle per waveform, one table address per point (phase = i << 22).
        // The waveforms come one after another, so the wave window shows
        // sine, square, triangle, sawtooth, ECG in that order.
        sel = 3'd0; for (i = 0; i < 1024; i = i + 1) begin read_at(i << 22, v); s_sine[i] = v; end
        sel = 3'd1; for (i = 0; i < 1024; i = i + 1) begin read_at(i << 22, v); s_sq[i]   = v; end
        sel = 3'd2; for (i = 0; i < 1024; i = i + 1) begin read_at(i << 22, v); s_tri[i]  = v; end
        sel = 3'd3; for (i = 0; i < 1024; i = i + 1) begin read_at(i << 22, v); s_saw[i]  = v; end
        sel = 3'd4; for (i = 0; i < 1024; i = i + 1) begin read_at(i << 22, v); s_ecg[i]  = v; end

        // sine: 0 at 0 deg, +FS at 90, 0 at 180, -FS at 270
        check(s_sine[0] == 0,                         "sine(0) != 0");
        check(s_sine[256] >= 32760,                   "sine(90 deg) not at +full scale");
        check(s_sine[512] > -100 && s_sine[512] < 100, "sine(180 deg) not near 0");
        check(s_sine[768] <= -32760,                  "sine(270 deg) not at -full scale");

        // triangle rises for half a cycle then falls; sawtooth rises all cycle
        mono_ok = 1;
        for (i = 1; i < 512; i = i + 1)  if (s_tri[i] <= s_tri[i-1]) mono_ok = 0;
        for (i = 513; i < 1024; i = i + 1) if (s_tri[i] >= s_tri[i-1]) mono_ok = 0;
        check(mono_ok == 1, "triangle is not rising then falling");
        check(s_tri[0] == -32768 && s_tri[511] > 32600, "triangle range wrong");

        mono_ok = 1;
        for (i = 1; i < 1024; i = i + 1) if (s_saw[i] <= s_saw[i-1]) mono_ok = 0;
        check(mono_ok == 1, "sawtooth is not a steady ramp");
        check(s_saw[0] == -32768 && s_saw[1023] > 32600, "sawtooth range wrong");

        // ECG: the R peak is the global maximum, at ~38.5 % of the beat
        vmax = -40000; imax = 0;
        for (i = 0; i < 1024; i = i + 1) if (s_ecg[i] > vmax) begin vmax = s_ecg[i]; imax = i; end
        check(imax > 384 && imax < 405, "ECG R peak not where expected");
        check(vmax > 28000, "ECG R peak too small");

        // silent selections
        sel = 3'd5; read_at(32'h4000_0000, v); check(v == 0, "sel=5 should output 0");
        sel = 3'd7; read_at(32'h4000_0000, v); check(v == 0, "sel=7 should output 0");

        fd = $fopen("out/shaper.txt");
        $fdisplay(fd, "# idx sine square50 triangle sawtooth ecg");
        for (i = 0; i < 1024; i = i + 1)
            $fdisplay(fd, "%0d %0d %0d %0d %0d %0d", i, s_sine[i], s_sq[i], s_tri[i], s_saw[i], s_ecg[i]);
        $fclose(fd);

        // ---- duty cycle: 1000 points per cycle, count the high ones ----
        fd = $fopen("out/shaper_duty.txt");
        $fdisplay(fd, "# duty_set duty_measured_percent");
        sel = 3'd1;
        for (d = 0; d < 5; d = d + 1) begin
            duty = duties[d];
            highs = 0;
            for (i = 0; i < 1000; i = i + 1) begin
                read_at(i * 32'd4294967, v);
                if (v > 0) highs = highs + 1;
            end
            $display("  square duty set %0d %% -> measured %0.1f %%", duties[d], highs / 10.0);
            $fdisplay(fd, "%0d %0.1f", duties[d], highs / 10.0);
            check((highs / 10.0 - duties[d]) <= 0.5 && (duties[d] - highs / 10.0) <= 0.5,
                  "duty cycle error > 0.5 %");
        end
        $fclose(fd);

        if (errors == 0) $display("RESULT tb_wave_shaper PASS (%0d checks)", checks);
        else             $display("RESULT tb_wave_shaper FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
