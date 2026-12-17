// Top-level Lab 3 tren Terasic DE10-Standard: equalizer am thanh 3 dai.
//   Line-in (hoac tone thu) -> equalizer (gain bass / mid / treble) -> codec -> LINE OUT
//
//  SW[1:0]  chon dai can chinh: 00 bass (< 250 Hz), 01 mid (250 Hz - 4 kHz), 10 treble (> 4 kHz), 11 ca ba
//  KEY3 / KEY2  gain cua dai dang chon +3 dB / -3 dB (-12 .. +12 dB, giu nut = tu lap)
//  KEY1     dua ca ba dai ve 0 dB            KEY0  reset
//  SW[3:2]  tone thu (khi SW7 = 0): 00 100 Hz, 01 1 kHz, 10 10 kHz, 11 ca ba tone cung luc
//  SW7      nguon am thanh: 0 tone thu, 1 Line-in (trung binh kenh trai va kenh phai)
//  SW8      headroom: 0 = 6 dB, 1 = 12 dB (tang gain duoc nhieu hon, tieng nho hon)
//  SW9      tat equalizer (bypass, giu nguyen muc headroom, de nghe so sanh A/B)
//  HEX      dai dang chon (L / C / H / A) va gain cua no theo dB
//  LEDR[0] codec da cau hinh  LEDR[1] loi I2C codec     LEDR[2] nhap nhay 1 Hz
//  LEDR[3] nguon Line-in      LEDR[4] headroom 12 dB    LEDR[5] bypass
//  LEDR[6] ngo ra bi cat (giu 0.2 s)     LEDR[7] / [8] / [9] gain bass / mid / treble khac 0 dB
//  Ngo ra codec: trai = phai = ngo ra equalizer.
module eq_top #(
    parameter SIM = 0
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
    localparam [23:0] DEB_STABLE = SIM ? 24'd20   : 24'd240000;
    localparam [23:0] REP_DELAY  = SIM ? 24'd4000 : 24'd6000000;
    localparam [23:0] REP_RATE   = SIM ? 24'd1000 : 24'd1200000;
    localparam        I2C_DIV    = SIM ? 4        : 30;
    localparam [23:0] INIT_DELAY = SIM ? 24'd200  : 24'd120000;
    localparam [13:0] CLIP_HOLD  = SIM ? 14'd20   : 14'd9600;     // 0.2 s tinh theo so mau

    // ---------------- clock va reset ----------------
    wire clk, locked, rst_n;
    pll_12m u_pll (.refclk(CLOCK_50), .rst(~KEY[0]), .outclk_0(clk), .locked(locked));
    reset_sync u_rst (.clk(clk), .arst_n(locked & KEY[0]), .rst_n(rst_n));

    reg [9:0] sw_meta, sw;
    always @(posedge clk) begin
        sw_meta <= SW;
        sw      <= sw_meta;
    end

    // ---------------- chinh gain ----------------
    wire up_p, down_p, flat_p;
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key3 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[3]), .level(), .press(up_p));
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key2 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[2]), .level(), .press(down_p));
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key1 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[1]), .level(), .press(flat_p));

    wire [3:0] gb, gm, gt;
    eq_ctrl u_ctrl (.clk(clk), .rst_n(rst_n), .band(sw[1:0]), .up(up_p), .down(down_p), .flat(flat_p),
                    .gb(gb), .gm(gm), .gt(gt));

    // ---------------- cau hinh codec (I2C) ----------------
    wire cfg_done, cfg_nack, scl_low, sda_low;
    codec_init #(.I2C_DIV(I2C_DIV), .INIT_DELAY(INIT_DELAY)) u_cfg (
        .clk(clk), .rst_n(rst_n), .done(cfg_done), .nack_seen(cfg_nack),
        .scl_low(scl_low), .sda_low(sda_low), .sda_in(FPGA_I2C_SDAT)
    );
    assign FPGA_I2C_SCLK = ~scl_low;
    assign FPGA_I2C_SDAT = sda_low ? 1'b0 : 1'bz;

    // ---------------- du lieu codec (I2S ra va vao) ----------------
    wire [23:0] out_word;
    wire        tick;
    i2s_tx u_i2s (
        .clk(clk), .rst_n(rst_n), .sample_l(out_word), .sample_r(out_word),
        .bclk(AUD_BCLK), .lrck(AUD_DACLRCK), .dacdat(AUD_DACDAT), .sample_req(tick)
    );
    assign AUD_ADCLRCK = AUD_DACLRCK;
    assign AUD_XCK     = clk;

    wire signed [23:0] line_l, line_r;
    i2s_rx u_rx (.clk(clk), .rst_n(rst_n), .bclk(AUD_BCLK), .lrck(AUD_DACLRCK), .adcdat(AUD_ADCDAT),
                 .left(line_l), .right(line_r), .valid_l());

    // ---------------- nguon am thanh ----------------
    wire signed [15:0] tone;
    tone_gen u_tone (.clk(clk), .rst_n(rst_n), .tick(tick), .sel(sw[3:2]), .tone(tone));

    wire signed [16:0] line_sum = $signed(line_l[23:8]) + $signed(line_r[23:8]);
    reg  signed [15:0] x;
    always @(posedge clk) x <= sw[7] ? line_sum[16:1] : tone;

    // ---------------- equalizer ----------------
    // nguon on dinh vai clock sau tick: cho equalizer bat dau tre 8 clock
    reg [7:0] tdl;
    always @(posedge clk) tdl <= rst_n ? {tdl[6:0], tick} : 8'd0;
    wire start = tdl[7];

    wire signed [15:0] y_eq;
    wire               eq_valid, eq_clip;
    eq_core u_eq (.clk(clk), .rst_n(rst_n), .en(start), .x(x), .hr12(sw[8]), .gb(gb), .gm(gm), .gt(gt),
                  .y(y_eq), .valid(eq_valid), .clip(eq_clip));

    // bypass giu nguyen muc headroom de khi so sanh A/B hai ben co do lon nhu nhau
    reg signed [15:0] y_byp;
    always @(posedge clk) if (start) y_byp <= sw[8] ? (x >>> 2) : (x >>> 1);

    wire signed [15:0] y_out = sw[9] ? y_byp : y_eq;
    assign out_word = {y_out, 8'h00};

    // ---------------- den trang thai ----------------
    reg [13:0] clip_cnt;
    always @(posedge clk) begin
        if (!rst_n)                       clip_cnt <= 14'd0;
        else if (eq_valid && eq_clip && !sw[9]) clip_cnt <= CLIP_HOLD;
        else if (tick && clip_cnt != 0)   clip_cnt <= clip_cnt - 1'b1;
    end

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

    reg [3:0] disp_idx;
    always @(*) begin
        case (sw[1:0])
            2'b01:   disp_idx = gm;
            2'b10:   disp_idx = gt;
            default: disp_idx = gb;
        endcase
    end
    eq_display u_disp (.band(sw[1:0]), .idx(disp_idx),
                       .hex0(HEX0), .hex1(HEX1), .hex2(HEX2), .hex3(HEX3), .hex4(HEX4), .hex5(HEX5));

    assign LEDR = {gt != 4'd4, gm != 4'd4, gb != 4'd4, clip_cnt != 0, sw[9], sw[8], sw[7],
                   heartbeat, cfg_nack, cfg_done};
endmodule

// Reset vao bat dong bo, nha ra dong bo.
module reset_sync (
    input  wire clk,
    input  wire arst_n,
    output wire rst_n
);
    reg [2:0] r;
    always @(posedge clk or negedge arst_n) begin
        if (!arst_n) r <= 3'b000;
        else         r <= {r[1:0], 1'b1};
    end
    assign rst_n = r[2];
endmodule
