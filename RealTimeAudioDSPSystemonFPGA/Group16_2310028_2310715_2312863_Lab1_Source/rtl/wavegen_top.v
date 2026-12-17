// Mach tong cua bo tao song cho kit Terasic DE10-Standard.
//
//  KEY[0] reset (cai dat lai codec)               KEY[1] ve gia tri mac dinh
//  KEY[2] giam                                    KEY[3] tang
//  SW[2:0] chon song: 0 sine, 1 vuong, 2 tam giac, 3 rang cua, 4 ECG, 5-7 tat
//  SW[3]   bat nhieu          SW[4] loai nhieu: 0 trang, 1 tone
//  SW[7:5] thong so duoc KEY[3]/KEY[2] chinh:
//          0 F tan so, 1 A bien do, 2 d duty, 3 n bien do nhieu, 4 r tan so nhieu
//  SW[9:8] buoc tan so: 1 / 10 / 100 / 1000 Hz
//
//  LEDR[0] da cai codec        LEDR[1] codec khong tra loi I2C (binh thuong phai tat)
//  LEDR[2] nhay 1 Hz khi dang gui mau
//  LEDR[3] dang bat nhieu      LEDR[4] PLL da khoa    LEDR[9:5] song dang chon
//  HEX5 chu cai + HEX4..HEX0 gia tri cua thong so chon boi SW[7:5]
module wavegen_top #(
    parameter SIM = 0        // 1 = rut ngan thoi gian chong doi va I2C khi mo phong
)(
    input  wire       CLOCK_50,
    input  wire [3:0] KEY,
    input  wire [9:0] SW,
    output wire [9:0] LEDR,
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5,
    output wire       AUD_XCK,
    output wire       AUD_BCLK,
    output wire       AUD_DACLRCK,
    output wire       AUD_DACDAT,
    output wire       AUD_ADCLRCK,
    input  wire       AUD_ADCDAT,
    output wire       FPGA_I2C_SCLK,
    inout  wire       FPGA_I2C_SDAT
);
    // Hang so thoi gian (o 12 MHz); gia tri nho dung khi mo phong (SIM = 1)
    localparam [23:0] DEB_STABLE = SIM ? 24'd20   : 24'd240000;   // 20 ms
    localparam [23:0] REP_DELAY  = SIM ? 24'd4000 : 24'd6000000;   // 0.5 s
    localparam [23:0] REP_RATE   = SIM ? 24'd1000 : 24'd1200000;   // 0.1 s
    localparam        I2C_DIV    = SIM ? 4        : 30;   // SCL 100 kHz
    localparam [23:0] INIT_DELAY = SIM ? 24'd200  : 24'd120000;   // 10 ms

    // ---------------- xung nhip va reset ----------------
    wire clk, locked, rst_n;
    // KEY[0] reset ca PLL, nen neu PLL mat khoa van luon khoi phuc duoc
    pll_12m u_pll (.refclk(CLOCK_50), .rst(~KEY[0]), .outclk_0(clk), .locked(locked));
    // Chi chay khi PLL da khoa VA KEY0 khong bi bam
    reset_sync u_rst (.clk(clk), .arst_n(locked & KEY[0]), .rst_n(rst_n));

    // Dong bo cong tac SW qua 2 thanh ghi (chong bat on)
    reg [9:0] sw_meta, sw;
    always @(posedge clk) begin
        sw_meta <= SW;
        sw      <= sw_meta;
    end

    // ---------------- nut bam va dieu khien ----------------
    wire up_p, down_p, preset_p;
    // Chong doi 3 nut: KEY3 tang, KEY2 giam, KEY1 ve mac dinh
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key3 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[3]), .level(), .press(up_p));
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key2 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[2]), .level(), .press(down_p));
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key1 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[1]), .level(), .press(preset_p));

    wire [4:0]  amp, namp;
    wire [6:0]  duty;
    wire [31:0] wave_inc, noise_inc;
    wire [16:0] disp_value;
    wire [2:0]  disp_target;

    // Giu thong so, doi Hz -> buoc pha
    control_unit u_ctrl (
        .clk(clk), .rst_n(rst_n), .up(up_p), .down(down_p), .preset(preset_p),
        .target(sw[7:5]), .step_sel(sw[9:8]),
        .freq_hz(), .amp(amp), .duty_pct(duty), .namp(namp), .nfreq_hz(),
        .wave_inc(wave_inc), .noise_inc(noise_inc),
        .disp_value(disp_value), .disp_target(disp_target)
    );

    // ---------------- cai dat codec (I2C) ----------------
    wire cfg_done, cfg_nack, scl_low, sda_low;
    codec_init #(.I2C_DIV(I2C_DIV), .INIT_DELAY(INIT_DELAY)) u_cfg (
        .clk(clk), .rst_n(rst_n), .done(cfg_done), .nack_seen(cfg_nack),
        .scl_low(scl_low), .sda_low(sda_low), .sda_in(FPGA_I2C_SDAT)
    );
    assign FPGA_I2C_SCLK = ~scl_low;                  // chi FPGA dieu khien SCL nen day thang len/xuong
    assign FPGA_I2C_SDAT = sda_low ? 1'b0 : 1'bz;     // cuc mang ho: tha day (z) de codec keo xuong khi ACK

    // ---------------- gui mau (I2S) ----------------
    wire [23:0] sample;
    wire        tick;
    // Cung mot mau cho ca kenh trai va phai; tick = nhip 48 kHz cho ca he thong
    i2s_tx u_i2s (
        .clk(clk), .rst_n(rst_n), .sample_l(sample), .sample_r(sample),
        .bclk(AUD_BCLK), .lrck(AUD_DACLRCK), .dacdat(AUD_DACDAT), .sample_req(tick)
    );
    assign AUD_ADCLRCK = AUD_DACLRCK;   // khong dung ADC, noi chung LRCK
    assign AUD_XCK     = clk;   // MCLK 12 MHz cho codec

    // ---------------- loi xu ly tin hieu ----------------
    wave_core u_core (
        .clk(clk), .rst_n(rst_n), .tick(tick),
        .wave_inc(wave_inc), .wave_sel(sw[2:0]), .duty_pct(duty), .amp(amp),
        .noise_en(sw[3]), .noise_type(sw[4]), .noise_inc(noise_inc), .namp(namp),
        .sample(sample), .clipped(), .dbg_wave(), .dbg_noise()
    );

    // ---------------- hien thi va den bao ----------------
    hex_display u_hex (
        .value(disp_value), .target(disp_target),
        .hex0(HEX0), .hex1(HEX1), .hex2(HEX2), .hex3(HEX3), .hex4(HEX4), .hex5(HEX5)
    );

    // Den nhay 1 Hz: dao trang thai moi 24000 tick (0.5 s)
    reg [14:0] hb_cnt;
    reg        heartbeat;
    always @(posedge clk) begin
        if (!rst_n) begin
            hb_cnt <= 15'd0; heartbeat <= 1'b0;
        end else if (tick) begin
            if (hb_cnt == 15'd23999) begin hb_cnt <= 15'd0; heartbeat <= ~heartbeat; end
            else hb_cnt <= hb_cnt + 1'b1;
        end
    end

    // Moi song mot den tren LEDR[9:5]
    reg [4:0] wave_led;
    always @(*) begin
        case (sw[2:0])
            3'd0: wave_led = 5'b00001;
            3'd1: wave_led = 5'b00010;
            3'd2: wave_led = 5'b00100;
            3'd3: wave_led = 5'b01000;
            3'd4: wave_led = 5'b10000;
            default: wave_led = 5'b00000;
        endcase
    end

    // LEDR: [9:5] song, [4] PLL khoa, [3] nhieu, [2] nhay, [1] loi I2C, [0] codec xong
    assign LEDR = {wave_led, locked, sw[3], heartbeat, cfg_nack, cfg_done};
endmodule

// Vao reset ngay lap tuc (khong dong bo), ra khoi reset dong bo sau 3 clk.
module reset_sync (
    input  wire clk,
    input  wire arst_n,
    output wire rst_n
);
    reg [2:0] r;
    always @(posedge clk or negedge arst_n) begin
        if (!arst_n) r <= 3'b000;   // vao reset ngay, khong cho clk
        else         r <= {r[1:0], 1'b1};   // day so 1 qua 3 thanh ghi
    end
    assign rst_n = r[2];   // rst_n len 1 sau 3 canh clk
endmodule
