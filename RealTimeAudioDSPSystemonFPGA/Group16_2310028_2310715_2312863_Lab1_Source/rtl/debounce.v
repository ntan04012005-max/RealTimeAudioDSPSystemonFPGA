// Khoi chong doi phim cho cac nut KEY cua DE10 (tich cuc muc thap).
// Tin hieu phai giu nguyen trang thai moi trong STABLE clk moi duoc chap nhan,
// nen tiep diem nay len nay xuong khong tao ra lan bam gia. `press` phat 1 xung
// moi lan bam, roi tu lap lai khi giu nut (sau REP_DELAY, moi REP_RATE).
module debounce #(
    parameter [23:0] STABLE    = 24'd240000,     // 20 ms o 12 MHz
    parameter [23:0] REP_DELAY = 24'd6000000,    // giu 0.5 s thi bat dau tu lap
    parameter [23:0] REP_RATE  = 24'd1200000     // sau do moi 0.1 s mot lan
)(
    input  wire clk,
    input  wire rst_n,
    input  wire btn_n,   // chan KEY, = 0 khi bam
    output reg  level,      // trang thai da loc, 1 = dang bam
    output reg  press       // xung 1 clk moi lan bam
);
    // dong bo qua 2 thanh ghi, dao lai thanh tich cuc muc cao
    reg s0, s1;
    always @(posedge clk) begin
        s0 <= ~btn_n;
        s1 <= s0;
    end

    reg [23:0] stab_cnt;   // dem thoi gian on dinh
    reg [23:0] hold_cnt;   // dem thoi gian giu nut

    always @(posedge clk) begin
        if (!rst_n) begin
            level <= 1'b0; press <= 1'b0; stab_cnt <= 24'd0; hold_cnt <= 24'd0;
        end else begin
            press <= 1'b0;   // mac dinh khong co xung

            if (s1 == level)   // giong trang thai cu: xoa bo dem
                stab_cnt <= 24'd0;
            else if (stab_cnt == STABLE - 1'b1) begin   // khac lien tuc du STABLE clk: chap nhan
                stab_cnt <= 24'd0;
                level    <= s1;
                if (s1) begin   // vua chuyen sang bam: phat xung
                    press    <= 1'b1;
                    hold_cnt <= 24'd0;
                end
            end else
                stab_cnt <= stab_cnt + 1'b1;   // chua du: dem tiep (nay ve thi bi xoa o tren)

            if (level && s1) begin   // dang giu nut
                if (hold_cnt == REP_DELAY - 1'b1) begin   // giu du REP_DELAY
                    press    <= 1'b1;
                    hold_cnt <= REP_DELAY - REP_RATE;   // lan sau chi can dem them REP_RATE
                end else
                    hold_cnt <= hold_cnt + 1'b1;
            end
        end
    end
endmodule
