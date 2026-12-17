`timescale 1ns/1ps
// Phat file demo_audio/demo_noisy_48k.wav qua 4 bo loc va hien, ben canh
// moi ngo ra RTL, ngo ra mong muon doc tu expected_after_fir.wav /
// expected_after_iir.wav (do mo hinh Python tao). Cac file WAV duoc doc
// truc tiep o day: 44 byte header, sau do la cac mau mono 16 bit little-endian.
//
// Moi 16 clk mot mau, voi clock 1302,083 ns = 20,833 us moi mau,
// tuc dung 48 kHz, nen truc thoi gian ModelSim chinh la thoi gian that cua am thanh
// (2 s am thanh = 2 000 ms tren cua so Wave). Chu ky clock khong lam thay doi
// ket qua: cac bo loc tinh theo nhip clk.
//   vsim -c -do run_wav.do        (dong lenh)    |    do gui_wav.do   (cua so Wave)
module tb_wav;
    localparam N   = 96000;
    localparam GAP = 16;

    reg clk = 1'b0;
    always #651.0417 clk = ~clk;
    reg rst_n = 1'b0;
    reg en = 1'b0;

    // ---------------- file WAV -> bo nho ----------------
    reg signed [15:0] m_noisy [0:N-1];
    reg signed [15:0] m_clean [0:N-1];
    reg signed [15:0] m_efir  [0:N-1];
    reg signed [15:0] m_eiir  [0:N-1];

    task read_wav(input [8*80-1:0] fname, input integer which);
        integer fd, k, lo, hi;
        begin
            fd = $fopen(fname, "rb");
            if (fd == 0) begin $display("cannot open %0s", fname); $finish; end
            for (k = 0; k < 44; k = k + 1) lo = $fgetc(fd);          // bo qua header
            for (k = 0; k < N; k = k + 1) begin
                lo = $fgetc(fd); hi = $fgetc(fd);
                case (which)
                    0: m_noisy[k] = {hi[7:0], lo[7:0]};
                    1: m_clean[k] = {hi[7:0], lo[7:0]};
                    2: m_efir[k]  = {hi[7:0], lo[7:0]};
                    default: m_eiir[k] = {hi[7:0], lo[7:0]};
                endcase
            end
            $fclose(fd);
        end
    endtask

    // ---------------- cac tin hieu hien tren cua so Wave ----------------
    reg signed [15:0] clean    = 0;   // am thanh goc truoc khi cong nhieu (tham chieu)
    reg signed [15:0] x        = 0;   // tin hieu vao co nhieu = file WAV dua vao cac bo loc
    reg signed [15:0] exp_fir  = 0;   // ngo ra FIR mong muon (mo hinh Python)
    reg signed [15:0] exp_iir  = 0;   // ngo ra IIR mong muon (mo hinh Python)

    wire signed [15:0] y_fir_base, y_fir_fold, y_iir_base, y_iir_fold;
    wire v_fb, v_ff, v_ib, v_if;
    fir_baseline           u_fb (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_fir_base), .valid(v_fb));
    fir_folded #(.FOLD(8)) u_ff (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_fir_fold), .valid(v_ff));
    iir_baseline           u_ib (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_iir_base), .valid(v_ib));
    iir_folded             u_if (.clk(clk), .rst_n(rst_n), .en(en), .x(x), .y(y_iir_fold), .valid(v_if));

    // hieu RTL - mong muon, kiem tra moi mau mot lan (sau khi moi ngo ra da co)
    reg signed [16:0] d_fir_base = 0, d_fir_fold = 0, d_iir_base = 0, d_iir_fold = 0;
    integer err_fb = 0, err_ff = 0, err_ib = 0, err_if = 0;

    integer i, fo;
    initial begin
        read_wav("../demo_audio/demo_noisy_48k.wav",     0);
        read_wav("../demo_audio/demo_clean_48k.wav",     1);
        read_wav("../demo_audio/expected_after_fir.wav", 2);
        read_wav("../demo_audio/expected_after_iir.wav", 3);
        fo = $fopen("out/wav_rtl.txt");

        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);
        for (i = 0; i < N; i = i + 1) begin
            @(negedge clk) begin
                x = m_noisy[i]; clean = m_clean[i]; exp_fir = m_efir[i]; exp_iir = m_eiir[i];
                en = 1'b1;
            end
            @(negedge clk) en = 1'b0;
            repeat (GAP - 2) @(negedge clk);          // do tre 1 / 10 / 3 / 11 clk < GAP
            d_fir_base = y_fir_base - exp_fir;  d_fir_fold = y_fir_fold - exp_fir;
            d_iir_base = y_iir_base - exp_iir;  d_iir_fold = y_iir_fold - exp_iir;
            if (d_fir_base != 0) err_fb = err_fb + 1;
            if (d_fir_fold != 0) err_ff = err_ff + 1;
            if (d_iir_base != 0) err_ib = err_ib + 1;
            if (d_iir_fold != 0) err_if = err_if + 1;
            $fdisplay(fo, "%0d %0d %0d %0d %0d %0d", i, x, y_fir_base, y_fir_fold, y_iir_base, y_iir_fold);
        end
        @(negedge clk);
        $fclose(fo);
        $display("WAV %0d samples | samples different from the expected WAV: FIR baseline %0d, FIR folded %0d, IIR baseline %0d, IIR folded %0d",
                 N, err_fb, err_ff, err_ib, err_if);
        if (err_fb + err_ff + err_ib + err_if == 0) $display("RESULT tb_wav PASS");
        else                                        $display("RESULT tb_wav FAIL");
        $stop;
    end
endmodule
