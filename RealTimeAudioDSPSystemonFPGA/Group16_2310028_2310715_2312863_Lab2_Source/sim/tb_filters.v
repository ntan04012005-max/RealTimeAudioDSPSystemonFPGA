`timescale 1ns/1ps
// Chay 4 bo loc (FIR goc/gap, IIR goc/gap) voi mot bo tin hieu thu
// va so tung mau ra voi mo hinh Python chinh xac tung bit.
//   vsim ... +VEC=<ten> +N=<so mau>   (file trong vectors/, do design_filters.py tao)
// Cu GAP clk dua vao mot mau moi; GAP phai lon hon do tre
// lon nhat cua ban gap (IIR gap: 5*NSEC + 1 = 11).
module tb_filters;
    parameter GAP  = 16;
    parameter FOLD = 8;
    parameter MAXN = 131072;

    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;
    reg en = 1'b0;
    reg signed [15:0] x = 16'sd0;

    wire signed [15:0] y_fb, y_ff, y_ib, y_if;
    wire v_fb, v_ff, v_ib, v_if;
    fir_baseline              u_fb (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_fb), .valid(v_fb));
    fir_folded #(.FOLD(FOLD)) u_ff (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_ff), .valid(v_ff));
    iir_baseline              u_ib (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_ib), .valid(v_ib));
    iir_folded                u_if (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_if), .valid(v_if));

    reg [15:0] xin   [0:MAXN-1];
    reg [15:0] e_fir [0:MAXN-1];
    reg [15:0] e_iir [0:MAXN-1];
    reg [8*64-1:0] vec;
    integer n, i;
    integer cnt_fb = 0, cnt_ff = 0, cnt_ib = 0, cnt_if = 0;
    integer err_fb = 0, err_ff = 0, err_ib = 0, err_if = 0;
    integer lat_fb = -1, lat_ff = -1, lat_ib = -1, lat_if = -1;
    integer t_en = 0, cyc = 0;
    integer fo;

    always @(posedge clk) cyc <= cyc + 1;

    // moi bo kiem tra so ngo ra voi mau mong muon cung chi so
    always @(posedge clk) if (v_fb) begin
        if (lat_fb < 0) lat_fb = cyc - t_en;
        if (y_fb !== $signed(e_fir[cnt_fb])) begin
            if (err_fb < 5) $display("  FIR baseline mismatch @%0d: got %0d exp %0d", cnt_fb, y_fb, $signed(e_fir[cnt_fb]));
            err_fb = err_fb + 1;
        end
        cnt_fb = cnt_fb + 1;
    end
    always @(posedge clk) if (v_ff) begin
        if (lat_ff < 0) lat_ff = cyc - t_en;
        if (y_ff !== $signed(e_fir[cnt_ff])) begin
            if (err_ff < 5) $display("  FIR folded mismatch @%0d: got %0d exp %0d", cnt_ff, y_ff, $signed(e_fir[cnt_ff]));
            err_ff = err_ff + 1;
        end
        $fdisplay(fo, "%0d %0d %0d %0d", cnt_ff, $signed(xin[cnt_ff]), y_fb, y_ff);
        cnt_ff = cnt_ff + 1;
    end
    always @(posedge clk) if (v_ib) begin
        if (lat_ib < 0) lat_ib = cyc - t_en;
        if (y_ib !== $signed(e_iir[cnt_ib])) begin
            if (err_ib < 5) $display("  IIR baseline mismatch @%0d: got %0d exp %0d", cnt_ib, y_ib, $signed(e_iir[cnt_ib]));
            err_ib = err_ib + 1;
        end
        cnt_ib = cnt_ib + 1;
    end
    always @(posedge clk) if (v_if) begin
        if (lat_if < 0) lat_if = cyc - t_en;
        if (y_if !== $signed(e_iir[cnt_if])) begin
            if (err_if < 5) $display("  IIR folded mismatch @%0d: got %0d exp %0d", cnt_if, y_if, $signed(e_iir[cnt_if]));
            err_if = err_if + 1;
        end
        cnt_if = cnt_if + 1;
    end

    // file ket qua IIR ghi rieng (cung chi so mau cho ca hai ban)
    integer fi;
    always @(posedge clk) if (v_if) $fdisplay(fi, "%0d %0d", cnt_if - 1, y_if);

    initial begin
        if (!$value$plusargs("VEC=%s", vec)) vec = "impulse";
        if (!$value$plusargs("N=%d", n))     n   = 256;
        $readmemh({"vectors/", vec, ".hex"},     xin,   0, n - 1);
        $readmemh({"vectors/", vec, "_fir.hex"}, e_fir, 0, n - 1);
        $readmemh({"vectors/", vec, "_iir.hex"}, e_iir, 0, n - 1);
        fo = $fopen({"out/", vec, "_rtl_fir.txt"});
        fi = $fopen({"out/", vec, "_rtl_iir.txt"});

        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);
        for (i = 0; i < n; i = i + 1) begin
            @(negedge clk) begin x = xin[i]; en = 1'b1; end
            if (i == 0) t_en = cyc;
            @(negedge clk) en = 1'b0;
            repeat (GAP - 1) @(negedge clk);
        end
        repeat (GAP + 4) @(posedge clk);
        $fclose(fo); $fclose(fi);

        $display("VEC %0s: %0d samples | latency (clk) FIRb %0d FIRf %0d IIRb %0d IIRf %0d",
                 vec, n, lat_fb, lat_ff, lat_ib, lat_if);
        $display("  outputs: FIRb %0d FIRf %0d IIRb %0d IIRf %0d | mismatches: FIRb %0d FIRf %0d IIRb %0d IIRf %0d",
                 cnt_fb, cnt_ff, cnt_ib, cnt_if, err_fb, err_ff, err_ib, err_if);
        if (err_fb + err_ff + err_ib + err_if == 0 && cnt_fb == n && cnt_ff == n && cnt_ib == n && cnt_if == n)
            $display("RESULT %0s PASS", vec);
        else
            $display("RESULT %0s FAIL", vec);
        $finish;
    end
endmodule
