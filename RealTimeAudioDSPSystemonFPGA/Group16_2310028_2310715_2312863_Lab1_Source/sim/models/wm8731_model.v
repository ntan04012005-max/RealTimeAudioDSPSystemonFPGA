`timescale 1ns/1ps
// Behavioural model of what the FPGA sees of the WM8731 audio codec.
//
//  I2C slave (7-bit address 0x1A): acknowledges each byte unless force_nack=1 or
//  the address is wrong, and logs every 16-bit register write.
//
//  I2S slave receiver: rebuilds the 24-bit left/right words the way the codec
//  does - the first BCLK rising edge after an LRCK change is the I2S delay bit,
//  the next 24 rising edges carry the data MSB first. LRCK low = left channel.
//  Every finished left word triggers the `left_word` event; the test benches
//  use it as their "oscilloscope probe".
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

    // START: SDA falls while SCL is high
    always @(negedge sda) if (scl === 1'b1) begin
        in_xfer = 1'b1; ack_phase = 1'b0; bitcnt = 0; bytecnt = 0; addr_ok = 1'b0;
    end

    // STOP: SDA rises while SCL is high
    always @(posedge sda) if (scl === 1'b1) begin
        in_xfer = 1'b0; sda_pull = 1'b0;
    end

    always @(posedge scl) if (in_xfer && !ack_phase && bitcnt < 8) begin
        sh = {sh[6:0], (sda === 1'b0) ? 1'b0 : 1'b1};
        bitcnt = bitcnt + 1;
    end

    always @(negedge scl) if (in_xfer) begin
        if (ack_phase) begin                  // ACK clock finished: release SDA
            sda_pull  = 1'b0;
            ack_phase = 1'b0;
            bitcnt    = 0;
            bytecnt   = bytecnt + 1;
        end else if (bitcnt == 8) begin       // a byte just arrived: answer it
            if (bytecnt == 0) addr_ok = (sh == 8'h34);
            if (bytecnt == 1) byte1 = sh;
            if (bytecnt == 2 && addr_ok && !force_nack) begin
                write_log[n_writes] = {byte1, sh};
                regs[byte1[7:1]]    = {byte1[0], sh};
                $display("[WM8731 %0t ns] R%0d <= 0x%03h", $time, byte1[7:1], {byte1[0], sh});
                n_writes = n_writes + 1;
            end
            if (addr_ok && !force_nack) sda_pull = 1'b1;    // ACK = pull SDA low
            else n_nacks = n_nacks + 1;                     // NACK = leave SDA high
            ack_phase = 1'b1;
        end
    end

    // ======================= I2S =======================
    // Words are framed only by real 0<->1 LRCK transitions, like the chip:
    // data seen before the first LRCK edge after reset is ignored.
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
        if (lr_changed) begin                 // first rising edge after LRCK edge = delay bit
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
