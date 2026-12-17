`timescale 1ns/1ps
// Debounce test with a deliberately bouncy button.
//  glitch shorter than STABLE      -> 0 presses
//  bouncy press + bouncy release   -> exactly 1 press
//  long hold                       -> 1 press + auto-repeats
module tb_debounce;
    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg  rst_n = 1'b0;
    reg  btn_n = 1'b1;
    wire level, press;

    localparam STABLE = 50, REP_DELAY = 3000, REP_RATE = 500;

    debounce #(.STABLE(STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) dut (
        .clk(clk), .rst_n(rst_n), .btn_n(btn_n), .level(level), .press(press));

    integer presses = 0;
    always @(posedge clk) if (press) presses = presses + 1;

    integer errors = 0, checks = 0;
    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin errors = errors + 1; $display("  FAIL: %0s", msg); end
        end
    endtask

    // contact bounce: random flips of 3..20 clk for about `len` clk
    task bounce(input integer len);
        integer t;
        begin
            t = 0;
            while (t < len) begin
                btn_n = ~btn_n;
                repeat (3 + {$random} % 18) @(posedge clk);
                t = t + 10;
            end
        end
    endtask

    integer before;
    initial begin
        $display("=== tb_debounce ===");
        repeat (5) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        repeat (100) @(posedge clk);

        before = presses;
        btn_n = 1'b0; repeat (30) @(posedge clk); btn_n = 1'b1;   // 30 clk glitch
        repeat (300) @(posedge clk);
        $display("  short glitch           -> %0d press(es)", presses - before);
        check(presses == before, "a glitch shorter than STABLE was counted");

        before = presses;
        bounce(200); btn_n = 1'b0;                                 // settle pressed
        repeat (1000) @(posedge clk);
        bounce(200); btn_n = 1'b1;                                 // settle released
        repeat (500) @(posedge clk);
        $display("  bouncy press/release   -> %0d press(es)", presses - before);
        check(presses - before == 1, "a bouncy press must count exactly once");

        before = presses;
        btn_n = 1'b0;
        repeat (STABLE + 5000) @(posedge clk);
        btn_n = 1'b1;
        repeat (500) @(posedge clk);
        // 1 at press, repeats at hold = 3000, 3500, 4000, 4500 clk -> 5 (or 6 at the edge)
        $display("  hold for 5000 clk      -> %0d press(es) (1 + auto-repeat)", presses - before);
        check(presses - before >= 5 && presses - before <= 6, "auto-repeat count wrong");

        if (errors == 0) $display("RESULT tb_debounce PASS (%0d checks)", checks);
        else             $display("RESULT tb_debounce FAIL (%0d of %0d checks failed)", errors, checks);
        $finish;
    end
endmodule
