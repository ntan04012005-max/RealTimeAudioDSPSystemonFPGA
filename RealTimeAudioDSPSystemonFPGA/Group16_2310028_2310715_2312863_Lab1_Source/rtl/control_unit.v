// Giu cac thong so cua nguoi dung, chinh thong so dang chon boi `target` khi co
// xung up/down (co chan trong khoang hop le) va doi tan so (Hz) thanh buoc pha NCO.
//   target: 0 tan so, 1 bien do, 2 duty, 3 bien do nhieu, 4 tan so nhieu
//           (5..7 coi nhu 0)
//   step_sel (chi cho tan so): 0 -> 1 Hz, 1 -> 10 Hz, 2 -> 100 Hz, 3 -> 1000 Hz
module control_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        up,          // xung 1 clk tu KEY3 (tang)
    input  wire        down,   // xung 1 clk tu KEY2 (giam)
    input  wire        preset,      // KEY1: ve gia tri mac dinh
    input  wire [2:0]  target,   // SW[7:5]: thong so dang chinh
    input  wire [1:0]  step_sel,   // SW[9:8]: buoc tan so
    output reg  [14:0] freq_hz,   // tan so song (Hz)
    output reg  [4:0]  amp,         // bien do 0..16 (16 = toan thang)
    output reg  [6:0]  duty_pct,    // duty 5..95 %
    output reg  [4:0]  namp,        // bien do nhieu 0..16
    output reg  [14:0] nfreq_hz,   // tan so nhieu (Hz)
    output reg  [31:0] wave_inc,   // buoc pha NCO song
    output reg  [31:0] noise_inc,   // buoc pha NCO nhieu
    output reg  [16:0] disp_value,   // gia tri dua ra LED 7 doan
    output reg  [2:0]  disp_target   // ten thong so dang hien thi
);
    localparam [14:0] F_MIN = 15'd1;   // tan so nho nhat 1 Hz
    localparam [14:0] F_MAX = 15'd20000;   // lon nhat 20 kHz (< fs/2 = 24 kHz)
    localparam [16:0] K_INC = 17'd89478;     // round(2^32 / 48000): doi Hz -> buoc pha

    // Gia tri mac dinh khi reset hoac bam KEY1
    localparam [14:0] DEF_FREQ  = 15'd1000;
    localparam [14:0] DEF_NFREQ = 15'd5000;
    localparam [4:0]  DEF_AMP   = 5'd12;
    localparam [4:0]  DEF_NAMP  = 5'd4;
    localparam [6:0]  DEF_DUTY  = 7'd50;

    // Buoc tang/giam tan so theo SW[9:8]
    reg [14:0] fstep;
    always @(*) begin
        case (step_sel)
            2'd0:    fstep = 15'd1;
            2'd1:    fstep = 15'd10;
            2'd2:    fstep = 15'd100;
            default: fstep = 15'd1000;
        endcase
    end

    wire [2:0] tgt = (target > 3'd4) ? 3'd0 : target;   // SW[7:5] = 5..7 coi nhu 0

    // Tang co chan tren: so f > F_MAX - s de khong phai tinh tong co the tran
    function [14:0] f_up(input [14:0] f, input [14:0] s);
        f_up = (f > F_MAX - s) ? F_MAX : f + s;
    endfunction

    // Giam co chan duoi: khong nho hon F_MIN
    function [14:0] f_down(input [14:0] f, input [14:0] s);
        f_down = (f <= s) ? F_MIN : f - s;
    endfunction

    // Chinh thong so dang chon moi khi co xung up/down
    always @(posedge clk) begin
        if (!rst_n || preset) begin   // reset hoac KEY1: ve mac dinh
            freq_hz  <= DEF_FREQ;
            amp      <= DEF_AMP;
            duty_pct <= DEF_DUTY;
            namp     <= DEF_NAMP;
            nfreq_hz <= DEF_NFREQ;
        end else if (up || down) begin
            case (tgt)
            // 0: tan so song, tang/giam theo fstep
            3'd0: freq_hz <= up ? f_up(freq_hz, fstep) : f_down(freq_hz, fstep);
            // 1: bien do 0..16, buoc 1
            3'd1: if (up && amp != 5'd16) amp <= amp + 1'b1;
                  else if (!up && amp != 5'd0) amp <= amp - 1'b1;
            // 2: duty 5..95 %, buoc 5
            3'd2: if (up && duty_pct < 7'd95) duty_pct <= duty_pct + 7'd5;
                  else if (!up && duty_pct > 7'd5) duty_pct <= duty_pct - 7'd5;
            // 3: bien do nhieu 0..16
            3'd3: if (up && namp != 5'd16) namp <= namp + 1'b1;
                  else if (!up && namp != 5'd0) namp <= namp - 1'b1;
            // 4: tan so nhieu
            default: nfreq_hz <= up ? f_up(nfreq_hz, fstep) : f_down(nfreq_hz, fstep);
            endcase
        end
    end

    // Doi Hz -> buoc pha va chon gia tri hien thi
    always @(posedge clk) begin
        wave_inc    <= freq_hz  * K_INC;   // 15 bit x 17 bit = 32 bit
        noise_inc   <= nfreq_hz * K_INC;
        disp_target <= tgt;
        case (tgt)   // them bit 0 phia truoc cho du 17 bit
            3'd0:    disp_value <= {2'b00, freq_hz};
            3'd1:    disp_value <= {12'd0, amp};
            3'd2:    disp_value <= {10'd0, duty_pct};
            3'd3:    disp_value <= {12'd0, namp};
            default: disp_value <= {2'b00, nfreq_hz};
        endcase
    end
endmodule
