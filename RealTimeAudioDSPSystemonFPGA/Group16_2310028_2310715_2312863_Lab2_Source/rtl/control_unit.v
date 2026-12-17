// Luu cac thong so nguoi dung, doi thong so duoc chon boi `target` khi nhan
// up/down (gioi han trong khoang cho phep) va doi tan so thanh buoc pha NCO.
//   target: 0 tan so, 1 bien do, 2 duty, 3 bien do nhieu, 4 tan so nhieu
//           (5..7 xu ly nhu 0)
//   step_sel (chi cho tan so): 0 -> 1 Hz, 1 -> 10 Hz, 2 -> 100 Hz, 3 -> 1000 Hz
module control_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        up,          // xung rong 1 clk
    input  wire        down,
    input  wire        preset,      // ve gia tri mac dinh
    input  wire [2:0]  target,
    input  wire [1:0]  step_sel,
    output reg  [14:0] freq_hz,
    output reg  [4:0]  amp,         // 0..16 (16 = toan thang)
    output reg  [6:0]  duty_pct,    // 5..95
    output reg  [4:0]  namp,        // 0..16
    output reg  [14:0] nfreq_hz,
    output reg  [31:0] wave_inc,
    output reg  [31:0] noise_inc,
    output reg  [16:0] disp_value,
    output reg  [2:0]  disp_target
);
    localparam [14:0] F_MIN = 15'd1;
    localparam [14:0] F_MAX = 15'd20000;
    localparam [16:0] K_INC = 17'd89478;     // round(2^32 / 48000): doi Hz -> buoc pha

    localparam [14:0] DEF_FREQ  = 15'd1000;
    localparam [14:0] DEF_NFREQ = 15'd5000;
    localparam [4:0]  DEF_AMP   = 5'd12;
    localparam [4:0]  DEF_NAMP  = 5'd4;
    localparam [6:0]  DEF_DUTY  = 7'd50;

    reg [14:0] fstep;
    always @(*) begin
        case (step_sel)
            2'd0:    fstep = 15'd1;
            2'd1:    fstep = 15'd10;
            2'd2:    fstep = 15'd100;
            default: fstep = 15'd1000;
        endcase
    end

    wire [2:0] tgt = (target > 3'd4) ? 3'd0 : target;

    function [14:0] f_up(input [14:0] f, input [14:0] s);
        f_up = (f > F_MAX - s) ? F_MAX : f + s;
    endfunction

    function [14:0] f_down(input [14:0] f, input [14:0] s);
        f_down = (f <= s) ? F_MIN : f - s;
    endfunction

    always @(posedge clk) begin
        if (!rst_n || preset) begin
            freq_hz  <= DEF_FREQ;
            amp      <= DEF_AMP;
            duty_pct <= DEF_DUTY;
            namp     <= DEF_NAMP;
            nfreq_hz <= DEF_NFREQ;
        end else if (up || down) begin
            case (tgt)
            3'd0: freq_hz <= up ? f_up(freq_hz, fstep) : f_down(freq_hz, fstep);
            3'd1: if (up && amp != 5'd16) amp <= amp + 1'b1;
                  else if (!up && amp != 5'd0) amp <= amp - 1'b1;
            3'd2: if (up && duty_pct < 7'd95) duty_pct <= duty_pct + 7'd5;
                  else if (!up && duty_pct > 7'd5) duty_pct <= duty_pct - 7'd5;
            3'd3: if (up && namp != 5'd16) namp <= namp + 1'b1;
                  else if (!up && namp != 5'd0) namp <= namp - 1'b1;
            default: nfreq_hz <= up ? f_up(nfreq_hz, fstep) : f_down(nfreq_hz, fstep);
            endcase
        end
    end

    always @(posedge clk) begin
        wave_inc    <= freq_hz  * K_INC;
        noise_inc   <= nfreq_hz * K_INC;
        disp_target <= tgt;
        case (tgt)
            3'd0:    disp_value <= {2'b00, freq_hz};
            3'd1:    disp_value <= {12'd0, amp};
            3'd2:    disp_value <= {10'd0, duty_pct};
            3'd3:    disp_value <= {12'd0, namp};
            default: disp_value <= {2'b00, nfreq_hz};
        endcase
    end
endmodule
