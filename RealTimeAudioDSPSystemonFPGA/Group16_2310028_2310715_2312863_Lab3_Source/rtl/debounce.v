// Khoi xu ly nut nhan cho cac KEY cua DE10 (tich cuc muc thap).
// Tin hieu vao phai giu trang thai moi du STABLE clk moi duoc chap nhan,
// nen doi phim khong tao ra lan nhan thua. `press` phat 1 xung moi lan nhan,
// roi lap lai khi giu nut (sau REP_DELAY, moi REP_RATE mot lan).
module debounce #(
    parameter [23:0] STABLE    = 24'd240000,     // 20 ms o 12 MHz
    parameter [23:0] REP_DELAY = 24'd6000000,    // 0,5 s truoc khi bat dau tu lap
    parameter [23:0] REP_RATE  = 24'd1200000     // sau do moi 0,1 s mot buoc
)(
    input  wire clk,
    input  wire rst_n,
    input  wire btn_n,
    output reg  level,      // trang thai da loc doi, 1 = dang nhan
    output reg  press       // xung rong 1 clk
);
    // dong bo qua 2 flip-flop, doi sang tich cuc muc cao
    reg s0, s1;
    always @(posedge clk) begin
        s0 <= ~btn_n;
        s1 <= s0;
    end

    reg [23:0] stab_cnt;
    reg [23:0] hold_cnt;

    always @(posedge clk) begin
        if (!rst_n) begin
            level <= 1'b0; press <= 1'b0; stab_cnt <= 24'd0; hold_cnt <= 24'd0;
        end else begin
            press <= 1'b0;

            if (s1 == level)
                stab_cnt <= 24'd0;
            else if (stab_cnt == STABLE - 1'b1) begin
                stab_cnt <= 24'd0;
                level    <= s1;
                if (s1) begin
                    press    <= 1'b1;
                    hold_cnt <= 24'd0;
                end
            end else
                stab_cnt <= stab_cnt + 1'b1;

            if (level && s1) begin
                if (hold_cnt == REP_DELAY - 1'b1) begin
                    press    <= 1'b1;
                    hold_cnt <= REP_DELAY - REP_RATE;
                end else
                    hold_cnt <= hold_cnt + 1'b1;
            end
        end
    end
endmodule
