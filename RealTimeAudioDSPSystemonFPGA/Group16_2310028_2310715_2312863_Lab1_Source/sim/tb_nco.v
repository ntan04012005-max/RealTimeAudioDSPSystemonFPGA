`timescale 1ns/1ps
// NCO test: run the accumulator for 48 000 steps (= 1 s at fs = 48 kHz) and
// count completed cycles. The count must equal the requested frequency (+-1).
module tb_nco;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg         rst_n = 1'b0;
    reg         en    = 1'b0;
    reg  [31:0] inc   = 32'd0;
    wire [31:0] phase;
    wire        wrap;

    nco dut (.clk(clk), .rst_n(rst_n), .en(en), .inc(inc), .phase(phase), .wrap(wrap));

    integer errors = 0, checks = 0, fd;

    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    task run_freq(input integer f_hz);
        integer n, wraps;
        real expected;
        begin
            inc = f_hz * 89478;                  // same constant as control_unit
            @(negedge clk) rst_n = 1'b0; en = 1'b0;
            @(negedge clk) rst_n = 1'b1;
            @(negedge clk) en = 1'b1;
            wraps = 0;
            for (n = 0; n < 48000; n = n + 1) begin
                @(posedge clk); #1;
                if (wrap) wraps = wraps + 1;
            end
            @(negedge clk) en = 1'b0;
            expected = f_hz * 89478.0 * 48000.0 / 4294967296.0;
            $display("  f = %5d Hz : %5d cycles in 1 s (ideal %.4f)", f_hz, wraps, expected);
            $fdisplay(fd, "%0d %0d %f", f_hz, wraps, expected);
            check((wraps - expected) <= 1.0 && (expected - wraps) <= 1.0, "cycle count off by more than 1");
        end
    endtask

    integer k;
    initial begin
        fd = $fopen("out/nco.txt");
        $fdisplay(fd, "# f_hz cycles_counted cycles_ideal");
        $display("=== tb_nco ===");

        // the phase must grow by exactly `inc` per enabled clock
        inc = 32'd123456789;
        @(negedge clk) rst_n = 1'b0;
        @(negedge clk) rst_n = 1'b1; en = 1'b1;
        for (k = 1; k <= 5; k = k + 1) begin
            @(posedge clk); #1;
            check(phase == k * 32'd123456789, "phase step is not exactly inc");
        end

        run_freq(1);
        run_freq(50);
        run_freq(440);
        run_freq(1000);
        run_freq(5000);
        run_freq(12345);
        run_freq(20000);

        $fclose(fd);
        if (errors == 0) $display("RESULT tb_nco PASS (%0d checks)", checks);
        else             $display("RESULT tb_nco FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
