// Bo phat I2C toi gian, chi ghi: START, 3 byte (moi byte co mot o ACK), STOP.
// Mot chu ky SCL = 4 phan tu, moi phan tu DIV clk: 12 MHz / (4 * 30) = 100 kHz.
// Moi bit: q0 dat SDA (SCL thap), q1 dua SCL len, q2 doc ACK, q3 dua SCL xuong.
// *_low = 1 nghia la keo day xuong 0; mach top bien sda_low thanh chan cuc mang ho.
module i2c_master_wr #(
    parameter DIV = 30   // so clk moi phan tu bit
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,      // xung 1 clk khi dang ranh: bat dau gui
    input  wire [23:0] data,       // {byte dia chi codec, byte 1, byte 2}
    output reg         busy,   // = 1 trong luc dang gui
    output reg         done,       // xung 1 clk khi da gui xong STOP
    output reg         nack,       // doc cung `done`: co byte khong duoc ACK
    output reg         scl_low,   // = 1: keo SCL xuong 0
    output reg         sda_low,   // = 1: keo SDA xuong 0
    input  wire        sda_in   // muc that tren day SDA
);
    reg  [15:0] div_cnt;   // bo dem chia tan
    wire        q_tick = (div_cnt == DIV - 1);   // = 1 moi DIV clk (2.5 us): sang phan tu tiep theo

    always @(posedge clk) begin
        if (!rst_n || !busy || q_tick) div_cnt <= 16'd0;
        else                           div_cnt <= div_cnt + 1'b1;
    end

    localparam S_IDLE = 2'd0, S_START = 2'd1, S_BIT = 2'd2, S_STOP = 2'd3;   // 4 trang thai
    reg [1:0]  state;
    reg [1:0]  q;          // phan tu cua bit, 0..3
    reg [1:0]  byte_idx;   // byte thu may, 0..2
    reg [3:0]  bit_idx;    // 0..7 bit du lieu, 8 = o ACK
    reg [23:0] sh;   // thanh ghi dich 24 bit can gui

    always @(posedge clk) begin
        if (!rst_n) begin
            state <= S_IDLE; busy <= 1'b0; done <= 1'b0; nack <= 1'b0;
            scl_low <= 1'b0; sda_low <= 1'b0;
            q <= 2'd0; byte_idx <= 2'd0; bit_idx <= 4'd0; sh <= 24'd0;
        end else begin
            done <= 1'b0;
            case (state)
            S_IDLE: begin
                scl_low <= 1'b0;   // nghi: tha SCL
                sda_low <= 1'b0;   // nghi: tha SDA
                // co lenh: chep du lieu, xoa cac bo dem, sang START
                if (start) begin
                    busy <= 1'b1; nack <= 1'b0; sh <= data;
                    q <= 2'd0; byte_idx <= 2'd0; bit_idx <= 4'd0;
                    state <= S_START;
                end
            end

            S_START: if (q_tick) begin          // START: SDA xuong trong luc SCL dang cao
                if (q == 2'd0) begin
                    sda_low <= 1'b1;   // q0: keo SDA xuong
                    q <= 2'd1;
                end else begin
                    scl_low <= 1'b1;   // q1: keo SCL xuong
                    q <= 2'd0;
                    state <= S_BIT;
                end
            end

            S_BIT: if (q_tick) begin
                q <= q + 1'b1;
                case (q)
                    2'd0: sda_low <= (bit_idx == 4'd8) ? 1'b0 : ~sh[23];  // o ACK: tha SDA; o du lieu: keo xuong neu bit = 0
                    2'd1: scl_low <= 1'b0;   // q1: tha SCL len, codec doc bit
                    2'd2: if (bit_idx == 4'd8 && sda_in) nack <= 1'b1;   // q2: o ACK ma SDA van 1 -> khong ACK
                    2'd3: begin
                        scl_low <= 1'b1;   // q3: keo SCL xuong
                        if (bit_idx == 4'd8) begin
                            bit_idx <= 4'd0;
                            if (byte_idx == 2'd2) state <= S_STOP;   // du 3 byte -> STOP
                            else                  byte_idx <= byte_idx + 1'b1;
                        end else begin
                            bit_idx <= bit_idx + 1'b1;
                            sh      <= {sh[22:0], 1'b0};   // dich trai: bit ke tiep len vi tri 23
                        end
                    end
                endcase
            end

            S_STOP: if (q_tick) begin           // STOP: SDA len trong luc SCL dang cao
                q <= q + 1'b1;
                case (q)
                    2'd0: sda_low <= 1'b1;   // q0: keo SDA xuong (SCL dang thap)
                    2'd1: scl_low <= 1'b0;   // q1: tha SCL len
                    2'd2: sda_low <= 1'b0;   // q2: tha SDA len -> dieu kien STOP
                    2'd3: begin busy <= 1'b0; done <= 1'b1; state <= S_IDLE; end   // q3: bao xong
                endcase
            end
            endcase
        end
    end
endmodule
