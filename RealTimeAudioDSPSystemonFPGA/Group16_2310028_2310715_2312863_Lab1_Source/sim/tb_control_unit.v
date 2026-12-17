`timescale 1ns/1ps
// control_unit test: default values, clamping at both ends of every range,
// frequency step sizes, Hz -> NCO step conversion, preset, and the value
// routed to the display.
module tb_control_unit;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg        rst_n = 1'b0;
    reg        up = 1'b0, down = 1'b0, preset = 1'b0;
    reg  [2:0] target = 3'd0;
    reg  [1:0] step_sel = 2'd0;
    wire [14:0] freq_hz, nfreq_hz;
    wire [4:0]  amp, namp;
    wire [6:0]  duty_pct;
    wire [31:0] wave_inc, noise_inc;
    wire [16:0] disp_value;
    wire [2:0]  disp_target;

    control_unit dut (
        .clk(clk), .rst_n(rst_n), .up(up), .down(down), .preset(preset),
        .target(target), .step_sel(step_sel),
        .freq_hz(freq_hz), .amp(amp), .duty_pct(duty_pct), .namp(namp), .nfreq_hz(nfreq_hz),
        .wave_inc(wave_inc), .noise_inc(noise_inc),
        .disp_value(disp_value), .disp_target(disp_target)
    );

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    // one-clock pulses, n times, with a few idle clocks in between
    task press_up(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge clk) up = 1'b1;
                @(negedge clk) up = 1'b0;
                repeat (2) @(negedge clk);
            end
        end
    endtask

    task press_down(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge clk) down = 1'b1;
                @(negedge clk) down = 1'b0;
                repeat (2) @(negedge clk);
            end
        end
    endtask

    task select(input [2:0] t, input [1:0] s);
        begin
            @(negedge clk) target = t; step_sel = s;
            repeat (3) @(negedge clk);   // display/increment registers follow one clock later
        end
    endtask

    initial begin
        $display("=== tb_control_unit ===");
        repeat (3) @(negedge clk);
        rst_n = 1'b1;
        repeat (3) @(negedge clk);

        // ---- defaults ----
        check(freq_hz == 1000 && amp == 12 && duty_pct == 50 && namp == 4 && nfreq_hz == 5000,
              "default values wrong");
        check(wave_inc  == 32'd1000 * 32'd89478, "wave_inc is not 1000 Hz * 89478");
        check(noise_inc == 32'd5000 * 32'd89478, "noise_inc is not 5000 Hz * 89478");
        check(disp_target == 3'd0 && disp_value == 17'd1000, "display should show F 1000");
        $display("  defaults: F=%0d A=%0d d=%0d n=%0d r=%0d, wave_inc=%0d",
                 freq_hz, amp, duty_pct, namp, nfreq_hz, wave_inc);

        // ---- frequency: steps of 1 / 10 / 100 / 1000 Hz and clamping ----
        select(3'd0, 2'd0); press_up(1);   check(freq_hz == 1001, "step 1 Hz");
        select(3'd0, 2'd1); press_up(1);   check(freq_hz == 1011, "step 10 Hz");
        select(3'd0, 2'd2); press_down(1); check(freq_hz == 911,  "step 100 Hz");
        select(3'd0, 2'd3); press_up(30);  check(freq_hz == 20000, "upper clamp 20000 Hz");
        press_down(30);                    check(freq_hz == 1,     "lower clamp 1 Hz");
        $display("  frequency clamps at %0d .. 20000 Hz", freq_hz);

        // ---- amplitude 0..16 ----
        select(3'd1, 2'd0); press_up(10);  check(amp == 16, "amplitude upper clamp 16");
        press_down(20);                    check(amp == 0,  "amplitude lower clamp 0");
        check(disp_target == 3'd1 && disp_value == 17'd0, "display should show A 0");

        // ---- duty 5..95 in steps of 5 ----
        select(3'd2, 2'd0); press_down(1); check(duty_pct == 45, "duty step 5 %");
        press_up(20);                      check(duty_pct == 95, "duty upper clamp 95");
        press_down(30);                    check(duty_pct == 5,  "duty lower clamp 5");

        // ---- noise amplitude and noise frequency ----
        select(3'd3, 2'd0); press_up(20);  check(namp == 16, "noise amplitude clamp 16");
        select(3'd4, 2'd3); press_up(2);   check(nfreq_hz == 7000, "noise frequency +2000");
        repeat (2) @(negedge clk);
        check(noise_inc == 32'd7000 * 32'd89478, "noise_inc follows noise frequency");
        check(disp_target == 3'd4 && disp_value == 17'd7000, "display should show r 7000");

        // ---- unused target codes behave like frequency ----
        select(3'd7, 2'd2); press_up(1);   check(freq_hz == 101, "target 7 edits frequency");

        // ---- preset restores everything ----
        @(negedge clk) preset = 1'b1;
        @(negedge clk) preset = 1'b0;
        repeat (2) @(negedge clk);
        check(freq_hz == 1000 && amp == 12 && duty_pct == 50 && namp == 4 && nfreq_hz == 5000,
              "preset did not restore the defaults");

        if (errors == 0) $display("RESULT tb_control_unit PASS (%0d checks)", checks);
        else             $display("RESULT tb_control_unit FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
