`timescale 1ns/1ps
// Mo hinh hanh vi cua codec am thanh WM8731 nhin tu phia FPGA.
//
//  I2C slave (dia chi 7 bit 0x1A): ACK moi byte tru khi force_nack=1 hoac
//  sai dia chi, va ghi lai moi lenh ghi thanh ghi 16 bit.
//
//  Khoi thu I2S slave: dung lai cac tu 24 bit trai/phai giong cach codec
//  lam - canh len BCLK dau tien sau khi LRCK doi la bit tre I2S,
//  24 canh len tiep theo mang du lieu, bit cao truoc. LRCK thap = kenh trai.
//  Moi tu kenh trai nhan xong kich su kien `left_word`; cac testbench
//  dung no nhu "que do may hien song".
module wm8731_model (
    input  wire scl,
    inout  wire sda,
    input  wire force_nack,
    input  wire bclk,
    input  wire lrck,
    input  wire dacdat
);
    // ======================= I2C =======================
    reg        sda_pull = 1'b0;
    assign sda = sda_pull ? 1'b0 : 1'bz;

    reg        in_xfer = 1'b0;
    reg        ack_phase = 1'b0;
    reg        addr_ok = 1'b0;
    reg [7:0]  sh = 8'd0;
    reg [7:0]  byte1 = 8'd0;
    integer    bitcnt = 0;
    integer    bytecnt = 0;

    integer    n_writes = 0;
    integer    n_nacks  = 0;
    reg [15:0] write_log [0:63];
    reg [8:0]  regs [0:15];

    integer k;
    initial for (k = 0; k < 16; k = k + 1) regs[k] = 9'h1FF;

    // START: SDA xuong khi SCL dang cao
    always @(negedge sda) if (scl === 1'b1) begin
        in_xfer = 1'b1; ack_phase = 1'b0; bitcnt = 0; bytecnt = 0; addr_ok = 1'b0;
    end

    // STOP: SDA len khi SCL dang cao
    always @(posedge sda) if (scl === 1'b1) begin
        in_xfer = 1'b0; sda_pull = 1'b0;
    end

    always @(posedge scl) if (in_xfer && !ack_phase && bitcnt < 8) begin
        sh = {sh[6:0], (sda === 1'b0) ? 1'b0 : 1'b1};
        bitcnt = bitcnt + 1;
    end

    always @(negedge scl) if (in_xfer) begin
        if (ack_phase) begin                  // het clock ACK: tha SDA
            sda_pull  = 1'b0;
            ack_phase = 1'b0;
            bitcnt    = 0;
            bytecnt   = bytecnt + 1;
        end else if (bitcnt == 8) begin       // vua nhan xong mot byte: tra loi
            if (bytecnt == 0) addr_ok = (sh == 8'h34);
            if (bytecnt == 1) byte1 = sh;
            if (bytecnt == 2 && addr_ok && !force_nack) begin
                write_log[n_writes] = {byte1, sh};
                regs[byte1[7:1]]    = {byte1[0], sh};
                $display("[WM8731 %0t ns] R%0d <= 0x%03h", $time, byte1[7:1], {byte1[0], sh});
                n_writes = n_writes + 1;
            end
            if (addr_ok && !force_nack) sda_pull = 1'b1;    // ACK = keo SDA xuong thap
            else n_nacks = n_nacks + 1;                     // NACK = de SDA o muc cao
            ack_phase = 1'b1;
        end
    end

    // ======================= I2S =======================
    // Cac tu chi duoc dong khung theo canh doi 0<->1 that cua LRCK, giong chip:
    // du lieu truoc canh LRCK dau tien sau reset bi bo qua.
    reg         lr_last    = 1'bx;
    reg         lr_changed = 1'b0;
    reg         cur_ch  = 1'b0;
    integer     nbits   = 99;
    reg  [23:0] acc     = 24'd0;
    reg  [23:0] last_left  = 24'd0;
    reg  [23:0] last_right = 24'd0;
    integer     n_left  = 0;
    integer     n_right = 0;
    event       left_word;
    event       right_word;

    always @(lrck) begin
        if ((lr_last === 1'b0 || lr_last === 1'b1) && (lrck === 1'b0 || lrck === 1'b1) && lrck !== lr_last)
            lr_changed = 1'b1;
        lr_last = lrck;
    end

    always @(posedge bclk) begin
        if (lr_changed) begin                 // canh len dau tien sau canh LRCK = bit tre
            lr_changed = 1'b0;
            cur_ch     = lrck;
            nbits      = 0;
            acc        = 24'd0;
        end else if (nbits < 24) begin
            acc   = {acc[22:0], dacdat};
            nbits = nbits + 1;
            if (nbits == 24) begin
                if (cur_ch == 1'b0) begin
                    last_left = acc;
                    n_left    = n_left + 1;
                    -> left_word;
                end else begin
                    last_right = acc;
                    n_right    = n_right + 1;
                    -> right_word;
                end
            end
        end
    end
endmodule
