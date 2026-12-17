`timescale 1ns/1ps
// Chay eq_core voi mot vector thu va so tung mau ra (ca co clip)
// voi mo hinh Python khop tung bit.
//   vsim ... +VEC=<ten> +N=<so mau> [+VDIR=<thu muc/>]   file nam trong vectors/ (hoac VDIR), do scripts/eq_gen.py tao
//   <ten>_x.hex ngo vao, <ten>_s.hex cach chinh {hr12, gain bass, mid, treble} cua tung mau,
//   <ten>_y.hex ngo ra mong muon, <ten>_c.hex co clip mong muon.
// Cu GAP clock thi dua vao mot mau moi kem cach chinh cua no (GAP > 49 = do tre).
module tb_eq;
    parameter GAP  = 64;
    parameter MAXN = 131072;

    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;
    reg en = 1'b0;
    reg signed [15:0] x = 16'sd0;
    reg        hr12 = 1'b0;
    reg  [3:0] gb = 4'd4, gm = 4'd4, gt = 4'd4;

    wire signed [15:0] y;
    wire valid, clip;
    eq_core dut (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .hr12(hr12), .gb(gb), .gm(gm), .gt(gt),
                 .y(y), .valid(valid), .clip(clip));

    reg [15:0] xin  [0:MAXN-1];
    reg [15:0] sin  [0:MAXN-1];
    reg [15:0] yexp [0:MAXN-1];
    reg [15:0] cexp [0:MAXN-1];
    reg [8*64-1:0] vec;
    reg [8*64-1:0] vdir;
    integer n, i, cnt = 0, err = 0, cerr = 0, lat = -1, t_en = 0, cyc = 0, fo;

    always @(posedge clk) cyc <= cyc + 1;

    // chi de xem tren cua so song: ngo ra mong muon cua mau vua xong va do lech
    reg signed [15:0] y_exp  = 16'sd0;
    reg signed [16:0] y_diff = 17'sd0;

    always @(posedge clk) if (valid) begin
        if (lat < 0) lat = cyc - t_en;
        if (y !== $signed(yexp[cnt])) begin
            if (err < 5) $display("  mismatch @%0d: got %0d expected %0d", cnt, y, $signed(yexp[cnt]));
            err = err + 1;
        end
        if (clip !== cexp[cnt][0]) cerr = cerr + 1;
        $fdisplay(fo, "%0d %0d %0d %0d", cnt, $signed(xin[cnt]), y, clip);
        y_exp  <= yexp[cnt];
        y_diff <= y - $signed(yexp[cnt]);
        cnt = cnt + 1;
    end

    initial begin
        if (!$value$plusargs("VEC=%s", vec)) vec = "impulse_flat";
        if (!$value$plusargs("N=%d", n))     n   = 2048;
        if (!$value$plusargs("VDIR=%s", vdir)) vdir = "vectors/";
        $readmemh({vdir, vec, "_x.hex"}, xin,  0, n - 1);
        $readmemh({vdir, vec, "_s.hex"}, sin,  0, n - 1);
        $readmemh({vdir, vec, "_y.hex"}, yexp, 0, n - 1);
        $readmemh({vdir, vec, "_c.hex"}, cexp, 0, n - 1);
        fo = $fopen({"out/", vec, "_rtl.txt"});

        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);
        for (i = 0; i < n; i = i + 1) begin
            @(negedge clk) begin
                x = xin[i];
                hr12 = sin[i][12]; gb = sin[i][11:8]; gm = sin[i][7:4]; gt = sin[i][3:0];
                en = 1'b1;
            end
            if (i == 0) t_en = cyc;
            @(negedge clk) en = 1'b0;
            repeat (GAP - 2) @(negedge clk);
        end
        repeat (GAP + 4) @(posedge clk);
        $fclose(fo);
        $display("VEC %0s: %0d samples, %0d outputs, latency %0d clk | output mismatches %0d, clip-flag mismatches %0d",
                 vec, n, cnt, lat, err, cerr);
        if (err == 0 && cerr == 0 && cnt == n) $display("RESULT %0s PASS", vec);
        else                                   $display("RESULT %0s FAIL", vec);
        $finish;
    end
endmodule
