`timescale 1ns/1ps
// Kiem tra tone_gen: 4 vi tri cua SW[3:2], moi vi tri 20 ms, tick = 48 kHz (moi 250 clk cua 12 MHz).
// Kiem tra tan so cua tung tone don (dem so lan cat 0 di len trong 20 ms) va in ra dinh cua no,
// kiem tra tung mau cua tin hieu tong: tone = s1/4 + s2/4 + s3/4.
module tb_tone_gen;
    reg clk = 1'b0;
    always #41.667 clk = ~clk;
    reg rst_n = 1'b0;
    reg [1:0] sel = 2'b00;
    reg [7:0] c = 0;
    reg tick = 1'b0;
    always @(posedge clk) begin
        c    <= (c == 8'd249) ? 8'd0 : c + 1'b1;
        tick <= (c == 8'd249);
    end
    wire signed [15:0] tone;
    tone_gen dut (.clk(clk), .rst_n(rst_n), .tick(tick), .sel(sel), .tone(tone));

    integer cross = 0, peak = 0, err = 0, errsum = 0, k;
    reg signed [15:0] prev = 0;
    always @(posedge clk) if (rst_n && c == 8'd100) begin      // giua chu ky lay mau
        if (prev < 0 && tone >= 0) cross = cross + 1;
        if (tone > peak) peak = tone;
        if (sel == 2'b11 && tone !== ((dut.s1 >>> 2) + (dut.s2 >>> 2) + (dut.s3 >>> 2))) errsum = errsum + 1;
        prev = tone;
    end
    task seg(input [1:0] s, input integer want);
        begin
            sel = s; cross = 0; peak = 0;
            repeat (960) @(posedge tick);
            $display("SW[3:2] = %b : %0d chu ky trong 20 ms, dinh = %0d", s, cross, peak);
            if (want > 0 && (cross < want - 1 || cross > want + 1)) err = err + 1;
        end
    endtask
    initial begin
        repeat (10) @(posedge clk); rst_n = 1'b1;
        seg(2'b00, 2); seg(2'b01, 20); seg(2'b10, 200); seg(2'b11, 0);
        if (err == 0 && errsum == 0) $display("RESULT tb_tone_gen PASS (tong 3 tone: %0d mau sai)", errsum);
        else                         $display("RESULT tb_tone_gen FAIL");
        $finish;
    end
endmodule
