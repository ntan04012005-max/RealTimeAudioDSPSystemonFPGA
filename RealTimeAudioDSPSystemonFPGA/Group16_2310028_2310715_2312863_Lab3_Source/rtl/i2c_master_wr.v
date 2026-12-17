// I2C master toi gian chi ghi: START, 3 byte (moi byte kem mot o ACK), STOP.
// Mot chu ky SCL = 4 phan tu, moi phan DIV clk: 12 MHz / (4 * 30) = 100 kHz.
// Moi bit: q0 dat SDA (SCL thap), q1 SCL cao, q2 doc ACK, q3 SCL thap.
// *_low = 1 keo day xuong thap; khoi top doi sda_low thanh chan cuc mang ho.
module i2c_master_wr #(
    parameter DIV = 30
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,      // xung 1 clk khi dang ranh
    input  wire [23:0] data,       // {byte dia chi thiet bi, byte 1, byte 2}
    output reg         busy,
    output reg         done,       // xung 1 clk khi da gui xong STOP
    output reg         nack,       // co hieu luc cung `done`: co byte khong duoc ACK
    output reg         scl_low,
    output reg         sda_low,
    input  wire        sda_in
);
    reg  [15:0] div_cnt;
    wire        q_tick = (div_cnt == DIV - 1);

    always @(posedge clk) begin
        if (!rst_n || !busy || q_tick) div_cnt <= 16'd0;
        else                           div_cnt <= div_cnt + 1'b1;
    end

    localparam S_IDLE = 2'd0, S_START = 2'd1, S_BIT = 2'd2, S_STOP = 2'd3;
    reg [1:0]  state;
    reg [1:0]  q;          // phan tu chu ky
    reg [1:0]  byte_idx;   // 0..2
    reg [3:0]  bit_idx;    // 0..7 bit du lieu, 8 = o ACK
    reg [23:0] sh;

    always @(posedge clk) begin
        if (!rst_n) begin
            state <= S_IDLE; busy <= 1'b0; done <= 1'b0; nack <= 1'b0;
            scl_low <= 1'b0; sda_low <= 1'b0;
            q <= 2'd0; byte_idx <= 2'd0; bit_idx <= 4'd0; sh <= 24'd0;
        end else begin
            done <= 1'b0;
            case (state)
            S_IDLE: begin
                scl_low <= 1'b0;
                sda_low <= 1'b0;
                if (start) begin
                    busy <= 1'b1; nack <= 1'b0; sh <= data;
                    q <= 2'd0; byte_idx <= 2'd0; bit_idx <= 4'd0;
                    state <= S_START;
                end
            end

            S_START: if (q_tick) begin          // SDA xuong khi SCL dang cao
                if (q == 2'd0) begin
                    sda_low <= 1'b1;
                    q <= 2'd1;
                end else begin
                    scl_low <= 1'b1;
                    q <= 2'd0;
                    state <= S_BIT;
                end
            end

            S_BIT: if (q_tick) begin
                q <= q + 1'b1;
                case (q)
                    2'd0: sda_low <= (bit_idx == 4'd8) ? 1'b0 : ~sh[23];  // tha SDA de codec tra ACK
                    2'd1: scl_low <= 1'b0;
                    2'd2: if (bit_idx == 4'd8 && sda_in) nack <= 1'b1;
                    2'd3: begin
                        scl_low <= 1'b1;
                        if (bit_idx == 4'd8) begin
                            bit_idx <= 4'd0;
                            if (byte_idx == 2'd2) state <= S_STOP;
                            else                  byte_idx <= byte_idx + 1'b1;
                        end else begin
                            bit_idx <= bit_idx + 1'b1;
                            sh      <= {sh[22:0], 1'b0};
                        end
                    end
                endcase
            end

            S_STOP: if (q_tick) begin           // SDA len khi SCL dang cao
                q <= q + 1'b1;
                case (q)
                    2'd0: sda_low <= 1'b1;
                    2'd1: scl_low <= 1'b0;
                    2'd2: sda_low <= 1'b0;
                    2'd3: begin busy <= 1'b0; done <= 1'b1; state <= S_IDLE; end
                endcase
            end
            endcase
        end
    end
endmodule
