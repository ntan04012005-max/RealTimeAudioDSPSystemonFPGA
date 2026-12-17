`timescale 1ns/1ps
// Mixer test: directed corner cases (especially overflow -> must clip, never
// wrap) plus 3000 random cases against a reference model.
module tb_mixer;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg  signed [15:0] wave = 0, noise = 0;
    reg         [4:0]  amp = 0, namp = 0;
    reg                noise_en = 0;
    wire        [23:0] sample;
    wire               clipped;

    mixer dut (.clk(clk), .wave(wave), .noise(noise), .amp(amp), .namp(namp),
               .noise_en(noise_en), .sample(sample), .clipped(clipped));

    integer errors = 0, checks = 0;

    function integer model(input integer w, input integer n, input integer a,
                           input integer na, input integer en);
        integer s;
        begin
            s = w * a + (en ? n * na : 0);
            s = s >>> 4;                       // floor division by 16, like the RTL
            if (s > 32767)  s = 32767;
            if (s < -32768) s = -32768;
            model = s;
        end
    endfunction

    task apply(input integer w, input integer n, input integer a, input integer na,
               input integer en, input [8*40-1:0] name);
        integer expv, got;
        begin
            @(negedge clk);
            wave = w; noise = n; amp = a; namp = na; noise_en = en;
            @(posedge clk); #1;
            expv = model(w, n, a, na, en);
            got  = $signed(sample[23:8]);
            checks = checks + 1;
            if (got !== expv || sample[7:0] !== 8'h00) begin
                errors = errors + 1;
                $display("  FAIL %0s: w=%0d n=%0d a=%0d na=%0d en=%0d -> got %0d, expected %0d",
                         name, w, n, a, na, en, got, expv);
            end else if (name != "")
                $display("  ok   %0s -> %0d%0s", name, got, clipped ? " (clipped)" : "");
        end
    endtask

    integer i;
    initial begin
        $display("=== tb_mixer ===");
        apply( 32767,      0, 16,  0, 0, "max wave, unity gain");
        apply(-32768,      0, 16,  0, 0, "min wave, unity gain");
        apply( 20000,      0,  8,  0, 0, "half gain");
        apply( 20000,      0,  0,  0, 0, "zero gain");
        apply( 10000,  30000, 16, 16, 0, "noise disabled is ignored");
        apply( 32767,  32767, 16, 16, 1, "overflow + : must clip to +FS");
        apply(-32768, -32768, 16, 16, 1, "overflow - : must clip to -FS");
        apply( 30000,   5000, 16, 16, 1, "small overflow +");
        apply(-30000,  -5000, 16, 16, 1, "small overflow -");
        apply( 30000,  -5000, 16, 16, 1, "opposite signs, no clip");
        apply(    -1,      0, 16,  0, 0, "-1 stays -1");

        for (i = 0; i < 3000; i = i + 1)
            apply($random % 32768, $random % 32768, {$random} % 17, {$random} % 17, {$random} % 2, "");

        if (errors == 0) $display("RESULT tb_mixer PASS (%0d checks)", checks);
        else             $display("RESULT tb_mixer FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
