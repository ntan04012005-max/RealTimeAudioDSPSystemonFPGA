`timescale 1ns/1ps
// Mo phong toan he thong eq_top (SIM = 1): mo hinh PLL, mo hinh WM8731 (I2C + phia DAC)
// va mot ADC gia lap gui 100 Hz + 1 kHz + 10 kHz (moi dai mot tone)
// len AUD_ADCDAT theo chuan I2S. Gain duoc chinh bang nut nhan, giong nhu
// tren kit. Moi khung codec duoc ghi ra file cung voi ngo vao x cua equalizer va
// cach chinh, roi tb_eq_check.py so tung bit voi mo hinh Python.
//   canh 1  Line-in, ca ba dai 0 dB
//   canh 2  bass +12 dB          (SW[1:0] = 00, KEY3 x4)
//   canh 3  mid -12 dB           (KEY1, SW[1:0] = 01, KEY2 x4)
//   canh 4  treble +12 dB        (KEY1, SW[1:0] = 10, KEY3 x4)
//   canh 5  bypass (SW9)
//   canh 6  tone thu cua FPGA (SW7 = 0, SW[3:2] = 11), ca ba dai -6 dB (SW[1:0] = 11), headroom 12 dB (SW8)
module tb_eq_top;
    reg        clk50 = 1'b0;
    always #10 clk50 = ~clk50;
    reg  [3:0] key = 4'b1110;            // dang nhan KEY0 = reset
    reg  [9:0] sw  = 10'b00_1000_0000;   // SW7 = 1: Line-in
    wire [9:0] ledr;
    wire [6:0] h0, h1, h2, h3, h4, h5;
    wire xck, bclk, daclrck, dacdat, adclrck, scl;
    wire sda;
    pullup (sda);
    reg  adcdat = 1'b0;

    eq_top #(.SIM(1)) dut (
        .CLOCK_50(clk50), .KEY(key), .SW(sw), .LEDR(ledr),
        .HEX0(h0), .HEX1(h1), .HEX2(h2), .HEX3(h3), .HEX4(h4), .HEX5(h5),
        .AUD_XCK(xck), .AUD_BCLK(bclk), .AUD_DACLRCK(daclrck), .AUD_DACDAT(dacdat),
        .AUD_ADCLRCK(adclrck), .AUD_ADCDAT(adcdat), .FPGA_I2C_SCLK(scl), .FPGA_I2C_SDAT(sda)
    );
    wm8731_model codec (.scl(scl), .sda(sda), .force_nack(1'b0), .bclk(bclk), .lrck(daclrck), .dacdat(dacdat));

    // ---------------- ADC gia lap: 100 Hz + 1 kHz + 10 kHz, moi tone 1/4 thang ----------------
    wire signed [15:0] s1, s2, s3;
    reg  [31:0] p1 = 0, p2 = 0, p3 = 0;
    sine_rom r1 (.clk(xck), .addr(p1[31:22]), .q(s1));
    sine_rom r2 (.clk(xck), .addr(p2[31:22]), .q(s2));
    sine_rom r3 (.clk(xck), .addr(p3[31:22]), .q(s3));
    reg  [23:0] adc_word = 0;
    reg         lr_prev = 1'b0;
    integer     bitn = 99;
    always @(negedge bclk) begin
        if (adclrck !== lr_prev) begin                 // sang kenh moi: bit tre, chot tu du lieu
            lr_prev = adclrck;
            bitn    = 0;
            adcdat <= 1'b0;
            if (adclrck == 1'b0) begin
                p1 = p1 + 32'd8947800; p2 = p2 + 32'd89478000; p3 = p3 + 32'd894780000;
            end
            adc_word = {(s1 >>> 2) + (s2 >>> 2) + (s3 >>> 2), 8'h00};
        end else if (bitn < 24) begin
            adcdat <= adc_word[23 - bitn];
            bitn    = bitn + 1;
        end else
            adcdat <= 1'b0;
    end

    // ---------------- ghi file: ngo vao va cach chinh luc equalizer bat dau, tu ra cua tung khung ----------------
    integer fo, scene = 0;
    reg signed [15:0] x_frame = 0;
    reg [15:0]        set_frame = 0;
    always @(posedge dut.clk) if (dut.start) begin
        x_frame   <= dut.x;
        set_frame <= {dut.sw[9], 2'b00, dut.sw[8], dut.gb, dut.gm, dut.gt};
    end
    always @(codec.right_word)
        $fdisplay(fo, "%0d %0d %0d %0d %0d %0d", scene, x_frame, set_frame,
                  $signed(codec.last_left), $signed(codec.last_right), ledr);

    task press(input integer k);
        begin
            key[k] = 1'b0; repeat (200) @(posedge dut.clk);
            key[k] = 1'b1; repeat (200) @(posedge dut.clk);
        end
    endtask

    task run_frames(input integer s, input integer nfr);
        begin
            scene = s;
            repeat (nfr) @(codec.right_word);
            scene = 0;
        end
    endtask

    task show(input [8*32-1:0] what);
        $display("[%0t] %0s  HEX = %h %h %h %h %h %h  LEDR = %b", $time, what, h5, h4, h3, h2, h1, h0, ledr);
    endtask

    integer j;
    initial begin
        fo = $fopen("out/top_frames.txt");
        #2000 key[0] = 1'b1;
        wait (ledr[0] === 1'b1);
        $display("[%0t] codec configured, nack = %b", $time, ledr[1]);
        run_frames(0, 300);  run_frames(1, 960);  show("scene 1 flat");
        sw[1:0] = 2'b00; for (j = 0; j < 4; j = j + 1) press(3);
        run_frames(0, 300);  run_frames(2, 960);  show("scene 2 bass +12");
        press(1); sw[1:0] = 2'b01; for (j = 0; j < 4; j = j + 1) press(2);
        run_frames(0, 300);  run_frames(3, 960);  show("scene 3 mid -12");
        press(1); sw[1:0] = 2'b10; for (j = 0; j < 4; j = j + 1) press(3);
        run_frames(0, 300);  run_frames(4, 960);  show("scene 4 treble +12");
        sw[9] = 1'b1;
        run_frames(0, 100);  run_frames(5, 480);  show("scene 5 bypass");
        sw[9] = 1'b0; press(1); sw[7] = 1'b0; sw[3:2] = 2'b11; sw[8] = 1'b1; sw[1:0] = 2'b11;
        press(2); press(2);
        run_frames(0, 300);  run_frames(6, 960);  show("scene 6 tones, all -6, hr12");
        $fclose(fo);
        if (ledr[1] === 1'b0 && ledr[0] === 1'b1) $display("RESULT tb_eq_top LEDS OK");
        else                                      $display("RESULT tb_eq_top LEDS FAIL");
        $finish;
    end
endmodule
