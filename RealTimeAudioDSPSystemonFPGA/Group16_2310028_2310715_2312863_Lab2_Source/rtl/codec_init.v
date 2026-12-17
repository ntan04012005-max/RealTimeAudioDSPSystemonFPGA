// Cau hinh WM8731 qua I2C mot lan sau reset, theo dung thu tu bat nguon
// trong datasheet: bat nguon nhung tat ngo ra, ghi moi thanh ghi, dat ACTIVE,
// roi moi bat ngo ra.
module codec_init #(
    parameter        I2C_DIV    = 30,
    parameter [23:0] INIT_DELAY = 24'd120000   // cho 10 ms (o 12 MHz) truoc lenh ghi dau tien
)(
    input  wire clk,
    input  wire rst_n,
    output reg  done,
    output reg  nack_seen,   // co giu: codec khong ACK it nhat mot byte
    output wire scl_low,
    output wire sda_low,
    input  wire sda_in
);
    localparam [3:0] LAST       = 4'd11;
    localparam [7:0] DEV_ADDR_W = 8'h34;       // dia chi 7 bit 0x1A, ghi

    // {dia chi thanh ghi [6:0], du lieu thanh ghi [8:0]}
    function [15:0] reg_word(input [3:0] i);
        case (i)
            4'd0:    reg_word = {7'h0F, 9'h000};  // R15 reset codec
            4'd1:    reg_word = {7'h06, 9'h012};  // R6  nguon: bat tat ca tru ngo ra va micro
            4'd2:    reg_word = {7'h00, 9'h017};  // R0  line in trai, 0 dB
            4'd3:    reg_word = {7'h01, 9'h017};  // R1  line in phai, 0 dB
            4'd4:    reg_word = {7'h02, 9'h079};  // R2  ngo ra tai nghe trai, 0 dB
            4'd5:    reg_word = {7'h03, 9'h079};  // R3  ngo ra tai nghe phai, 0 dB
            4'd6:    reg_word = {7'h04, 9'h012};  // R4  duong analog: bat DAC, tat micro, khong noi tat
            4'd7:    reg_word = {7'h05, 9'h000};  // R5  duong so: tat che do cam cua DAC
            4'd8:    reg_word = {7'h07, 9'h00A};  // R7  dinh dang: I2S, 24 bit, codec la slave
            4'd9:    reg_word = {7'h08, 9'h001};  // R8  che do USB, MCLK 12 MHz -> fs 48 kHz
            4'd10:   reg_word = {7'h09, 9'h001};  // R9  kich hoat (ACTIVE)
            default: reg_word = {7'h06, 9'h002};  // R6  nguon: bat ngo ra (chi tat micro)
        endcase
    endfunction

    localparam ST_DELAY = 3'd0, ST_SEND = 3'd1, ST_WAIT = 3'd2, ST_GAP = 3'd3, ST_DONE = 3'd4;
    reg  [2:0]  st;
    reg  [23:0] cnt;
    reg  [3:0]  idx;
    reg         i2c_start;
    wire        i2c_busy, i2c_done, i2c_nack;

    i2c_master_wr #(.DIV(I2C_DIV)) u_i2c (
        .clk(clk), .rst_n(rst_n), .start(i2c_start), .data({DEV_ADDR_W, reg_word(idx)}),
        .busy(i2c_busy), .done(i2c_done), .nack(i2c_nack),
        .scl_low(scl_low), .sda_low(sda_low), .sda_in(sda_in)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            st <= ST_DELAY; cnt <= 24'd0; idx <= 4'd0;
            i2c_start <= 1'b0; done <= 1'b0; nack_seen <= 1'b0;
        end else begin
            i2c_start <= 1'b0;
            case (st)
            ST_DELAY: if (cnt == INIT_DELAY) begin cnt <= 24'd0; st <= ST_SEND; end
                      else cnt <= cnt + 1'b1;
            ST_SEND:  begin i2c_start <= 1'b1; st <= ST_WAIT; end
            ST_WAIT:  if (i2c_done) begin
                          if (i2c_nack) nack_seen <= 1'b1;
                          if (idx == LAST) st <= ST_DONE;
                          else begin idx <= idx + 1'b1; st <= ST_GAP; end
                      end
            ST_GAP:   if (cnt == 8 * I2C_DIV) begin cnt <= 24'd0; st <= ST_SEND; end
                      else cnt <= cnt + 1'b1;
            default:  done <= 1'b1;
            endcase
        end
    end
endmodule
