`timescale 1ns/1ps
// Kiem tra toan he thong lab2_top (SIM = 1): mo hinh PLL, mo hinh WM8731 phia DAC,
// va mot ADC hanh vi gui tin hieu thu tren AUD_ADCDAT theo chuan I2S.
// Moi tu codec giai ma duoc (trai va phai) duoc ghi ra file cho
// tb_lab2_check.py kiem tra ket qua loc voi mo hinh Python.
//   canh 1  bo tao song: sine 1 kHz + tone 5 kHz, FIR gap
//   canh 2  cung tin hieu vao, IIR gap
//   canh 3  cung tin hieu vao, FIR, roi nhan KEY1 -> ban goc
//   canh 4  Line-in (ADC: 1 kHz + 6 kHz), khong nhieu FPGA, IIR gap
//   canh 5  khong loc
module tb_lab2_top;
    reg        clk50 = 1'b0;
    always #10 clk50 = ~clk50;
    reg  [3:0] key = 4'b1110;            // nhan KEY0 = reset
    reg  [9:0] sw  = 10'd0;
    wire [9:0] ledr;
    wire [6:0] h0, h1, h2, h3, h4, h5;
    wire xck, bclk, daclrck, dacdat, adclrck, scl;
    wire sda;
    pullup (sda);
    reg  adcdat = 1'b0;

    lab2_top #(.SIM(1)) dut (
        .CLOCK_50(clk50), .KEY(key), .SW(sw), .LEDR(ledr),
        .HEX0(h0), .HEX1(h1), .HEX2(h2), .HEX3(h3), .HEX4(h4), .HEX5(h5),
        .AUD_XCK(xck), .AUD_BCLK(bclk), .AUD_DACLRCK(daclrck), .AUD_DACDAT(dacdat),
        .AUD_ADCLRCK(adclrck), .AUD_ADCDAT(adcdat), .FPGA_I2C_SCLK(scl), .FPGA_I2C_SDAT(sda)
    );
    wm8731_model codec (.scl(scl), .sda(sda), .force_nack(1'b0), .bclk(bclk), .lrck(daclrck), .dacdat(dacdat));

    // ---------------- ADC hanh vi: 1 kHz + 6 kHz tren ca hai kenh ----------------
    wire signed [15:0] s1, s6;
    reg  [31:0] ph1 = 0, ph6 = 0;
    sine_rom r1 (.clk(xck), .addr(ph1[31:22]), .q(s1));
    sine_rom r6 (.clk(xck), .addr(ph6[31:22]), .q(s6));
    reg  [23:0] adc_word = 0;
    reg         lr_prev = 1'b0;
    integer     bitn = 99;
    always @(negedge bclk) begin
        if (adclrck !== lr_prev) begin             // kenh moi: bit tre, chot tu du lieu
            lr_prev  = adclrck;
            bitn     = 0;
            adcdat  <= 1'b0;
            if (adclrck == 1'b0) begin
                ph1 = ph1 + 32'd89478000;           // 1 kHz
                ph6 = ph6 + 32'd536868000;          // 6 kHz
            end
            adc_word = {($signed(s1) * 5 + $signed(s6) * 3) >>> 3, 8'h00};   // 0.625*s1 + 0.375*s6
        end else if (bitn < 24) begin
            adcdat <= adc_word[23 - bitn];
            bitn    = bitn + 1;
        end else
            adcdat <= 1'b0;
    end

    // ---------------- ghi lai moi khung giai ma duoc ----------------
    // Codec nhan cung mot tin hieu (dang chon) tren ca hai kenh, nen tin hieu
    // vao bo loc duoc ghi truc tiep: x duoc chot dung luc cac bo loc nhan (start).
    // Tu ngo ra cua khung k la ket qua loc cua mau thuoc khung k-1.
    integer fo, scene = 0;
    reg signed [15:0] x_frame = 0;
    always @(posedge dut.clk) if (dut.start) x_frame <= dut.x;
    always @(codec.right_word)
        $fdisplay(fo, "%0d %0d %0d %0d %0d", scene, x_frame, $signed(codec.last_left), $signed(codec.last_right), ledr);

    task press_key1;
        begin
            key[1] = 1'b0; repeat (200) @(posedge dut.clk);
            key[1] = 1'b1; repeat (200) @(posedge dut.clk);
        end
    endtask

    task run_frames(input integer s, input integer nfr);
        begin
            scene = s;
            repeat (nfr) @(codec.right_word);
            scene = 0;                              // cac khung ghi trong luc gat cong tac khong thuoc canh nao
        end
    endtask

    initial begin
        fo = $fopen("out/top_frames.txt");
        // bo tao song: sine (SW[2:0]=000), bat nhieu (SW3), tone (SW4), FIR (SW[9:8]=01)
        sw = 10'b01_0_00_1_1_000;
        #2000 key[0] = 1'b1;
        wait (ledr[0] === 1'b1);                   // codec da cau hinh
        $display("[%0t] codec configured, nack = %b, LEDR = %b", $time, ledr[1], ledr);
        run_frames(0, 100);                        // cho on dinh
        run_frames(1, 480);                        // canh 1: FIR gap
        sw[9:8] = 2'b10; run_frames(0, 100); run_frames(2, 480);      // canh 2: IIR gap
        sw[9:8] = 2'b01; press_key1;                                  // ban goc
        run_frames(0, 100); run_frames(3, 480);                       // canh 3: FIR goc
        $display("[%0t] after KEY1: folded LED = %b (expect 0)", $time, ledr[7]);
        press_key1;                                                   // quay lai ban gap
        sw[7] = 1'b1; sw[3] = 1'b0; sw[9:8] = 2'b10;                  // Line-in, khong nhieu FPGA, IIR
        run_frames(0, 150); run_frames(4, 480);                       // canh 4
        sw[9:8] = 2'b00; sw[7] = 1'b0; sw[3] = 1'b1;
        run_frames(0, 100); run_frames(5, 240);                       // canh 5: khong loc
        $fclose(fo);
        $display("LEDR at end = %b  (bit9 mismatch must be 0, bit1 nack must be 0)", ledr);
        if (ledr[9] === 1'b0 && ledr[1] === 1'b0 && ledr[0] === 1'b1) $display("RESULT tb_lab2_top LEDS OK");
        else                                                          $display("RESULT tb_lab2_top LEDS FAIL");
        $finish;
    end
endmodule
