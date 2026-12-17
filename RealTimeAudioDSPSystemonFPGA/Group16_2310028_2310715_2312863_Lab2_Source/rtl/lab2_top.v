// Khoi top Lab 2 cho kit Terasic DE10-Standard: tin hieu co nhieu -> FIR / IIR -> codec.
//
//  Nguon tin hieu co nhieu (SW[7]):  0 bo tao song Lab 1,  1 am thanh Line-in
//    nhieu cua Lab 1 (SW[3] bat, SW[4] 0 trang / 1 tone) cong duoc vao ca hai nguon
//  Bo loc (SW[9:8]):  00 khong loc   01 FIR 64 tap   10 IIR Butterworth bac 4   11 khong loc
//  Kien truc (KEY1 doi):  ban gap (mac dinh, LEDR7 sang) / ban goc
//
//  Ngo ra codec:  trai = phai = tin hieu dang chon: da loc (FIR / IIR) hoac,
//                 khi khong loc (SW[9:8] = 00), chinh tin hieu vao co nhieu
//
//  Giu dieu khien cua Lab 1: SW[2:0] dang song, KEY3/KEY2 tang/giam gia tri
//    chon boi SW[6:5]: 00 F tan so, 01 A bien do, 10 n bien do nhieu,
//    11 r tan so nhieu (buoc tan so 100 Hz). KEY0 = reset (ve mac dinh).
//
//  LEDR[0] codec da cau hinh   LEDR[1] loi I2C codec   LEDR[2] nhay 1 Hz
//  LEDR[3] dang bat nhieu    LEDR[4] PLL da khoa      LEDR[5] FIR   LEDR[6] IIR
//  LEDR[7] kien truc gap   LEDR[8] nguon Line-in
//  LEDR[9] ban goc va ban gap da tung khac nhau (phai luon tat)
module lab2_top #(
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

    // ---------------- clock va reset ----------------
    wire clk, locked, rst_n;
    pll_12m u_pll (.refclk(CLOCK_50), .rst(~KEY[0]), .outclk_0(clk), .locked(locked));
    reset_sync u_rst (.clk(clk), .arst_n(locked & KEY[0]), .rst_n(rst_n));

    reg [9:0] sw_meta, sw;
    always @(posedge clk) begin
        sw_meta <= SW;
        sw      <= sw_meta;
    end

    // ---------------- dieu khien cua nguoi dung ----------------
    wire up_p, down_p, key1_level;
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key3 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[3]), .level(), .press(up_p));
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key2 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[2]), .level(), .press(down_p));
    debounce #(.STABLE(DEB_STABLE), .REP_DELAY(REP_DELAY), .REP_RATE(REP_RATE)) u_key1 (
        .clk(clk), .rst_n(rst_n), .btn_n(KEY[1]), .level(key1_level), .press());

    // KEY1 doi ban goc / ban gap moi lan nhan mot lan (khong tu lap)
    reg folded, key1_d;
    always @(posedge clk) begin
        if (!rst_n) begin
            folded <= 1'b1; key1_d <= 1'b0;
        end else begin
            key1_d <= key1_level;
            if (key1_level & ~key1_d) folded <= ~folded;
        end
    end

    reg [2:0] target;
    always @(*) begin
        case (sw[6:5])
            2'd0:    target = 3'd0;     // F tan so
            2'd1:    target = 3'd1;     // A bien do
            2'd2:    target = 3'd3;     // n bien do nhieu
            default: target = 3'd4;     // r tan so nhieu
        endcase
    end

    wire [4:0]  amp, namp;
    wire [6:0]  duty;
    wire [31:0] wave_inc, noise_inc;
    wire [16:0] disp_value;
    wire [2:0]  disp_target;
    control_unit u_ctrl (
        .clk(clk), .rst_n(rst_n), .up(up_p), .down(down_p), .preset(1'b0),
        .target(target), .step_sel(2'd2),
        .freq_hz(), .amp(amp), .duty_pct(duty), .namp(namp), .nfreq_hz(),
        .wave_inc(wave_inc), .noise_inc(noise_inc),
        .disp_value(disp_value), .disp_target(disp_target)
    );

    // ---------------- cau hinh codec (I2C) ----------------
    wire cfg_done, cfg_nack, scl_low, sda_low;
    codec_init #(.I2C_DIV(I2C_DIV), .INIT_DELAY(INIT_DELAY)) u_cfg (
        .clk(clk), .rst_n(rst_n), .done(cfg_done), .nack_seen(cfg_nack),
        .scl_low(scl_low), .sda_low(sda_low), .sda_in(FPGA_I2C_SDAT)
    );
    assign FPGA_I2C_SCLK = ~scl_low;
    assign FPGA_I2C_SDAT = sda_low ? 1'b0 : 1'bz;

    // ---------------- du lieu codec (I2S ra va vao) ----------------
    wire [23:0] out_l, out_r;
    wire        tick;
    i2s_tx u_i2s (
        .clk(clk), .rst_n(rst_n), .sample_l(out_l), .sample_r(out_r),
        .bclk(AUD_BCLK), .lrck(AUD_DACLRCK), .dacdat(AUD_DACDAT), .sample_req(tick)
    );
    assign AUD_ADCLRCK = AUD_DACLRCK;
    assign AUD_XCK     = clk;

    wire signed [23:0] line_l;
    i2s_rx u_rx (.clk(clk), .rst_n(rst_n), .bclk(AUD_BCLK), .lrck(AUD_DACLRCK), .adcdat(AUD_ADCDAT),
                 .left(line_l), .right(), .valid_l());

    // ---------------- nguon tin hieu co nhieu ----------------
    wire        src_ext = sw[7];
    wire [23:0] noisy;
    lab2_core u_core (
        .clk(clk), .rst_n(rst_n), .tick(tick),
        .wave_inc(wave_inc), .wave_sel(sw[2:0]), .duty_pct(duty), .amp(amp),
        .noise_en(sw[3]), .noise_type(sw[4]), .noise_inc(noise_inc), .namp(namp),
        .src_ext(src_ext), .ext_in(line_l[23:8]), .sample(noisy), .clipped()
    );

    // ---------------- cac bo loc ----------------
    // mau moi cua loi on dinh sau tick vai clk: cho cac bo loc bat dau sau 8 clk
    reg [7:0] tdl;
    always @(posedge clk) tdl <= rst_n ? {tdl[6:0], tick} : 8'd0;
    wire              start = tdl[7];
    wire signed [15:0] x    = noisy[23:8];

    wire signed [15:0] y_fb, y_ff, y_ib, y_if;
    wire v_fb, v_ff, v_ib, v_if;
    fir_baseline           u_fir_b (.clk(clk), .rst_n(rst_n), .en(start), .x(x), .y(y_fb), .valid(v_fb));
    fir_folded #(.FOLD(8)) u_fir_f (.clk(clk), .rst_n(rst_n), .en(start), .x(x), .y(y_ff), .valid(v_ff));
    iir_baseline           u_iir_b (.clk(clk), .rst_n(rst_n), .en(start), .x(x), .y(y_ib), .valid(v_ib));
    iir_folded             u_iir_f (.clk(clk), .rst_n(rst_n), .en(start), .x(x), .y(y_if), .valid(v_if));

    // ban goc va ban gap phai giong nhau o moi mau, neu khac thi bat co loi (giu)
    reg mismatch;
    always @(posedge clk) begin
        if (!rst_n) mismatch <= 1'b0;
        else if ((v_ff && y_ff != y_fb) || (v_if && y_if != y_ib)) mismatch <= 1'b1;
    end

    reg signed [15:0] y_sel;
    wire use_fir = (sw[9:8] == 2'b01);
    wire use_iir = (sw[9:8] == 2'b10);
    always @(*) begin
        if (use_fir)      y_sel = folded ? y_ff : y_fb;
        else if (use_iir) y_sel = folded ? y_if : y_ib;
        else              y_sel = x;
    end

    // ca hai kenh mang tin hieu dang chon (da loc, hoac tin hieu vao co nhieu khi khong loc),
    // nen chi can mot cap 3.5 mm -> BNC o kenh nao cung thay
    assign out_r = {y_sel, 8'h00};
    assign out_l = out_r;

    // ---------------- hien thi va trang thai ----------------
    hex_display u_hex (
        .value(disp_value), .target(disp_target),
        .hex0(HEX0), .hex1(HEX1), .hex2(HEX2), .hex3(HEX3), .hex4(HEX4), .hex5(HEX5)
    );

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

    assign LEDR = {mismatch, src_ext, folded, use_iir, use_fir, locked, sw[3], heartbeat, cfg_nack, cfg_done};
endmodule

// Vao reset khong dong bo, ra khoi reset dong bo.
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
