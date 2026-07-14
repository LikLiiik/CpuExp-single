`timescale 1ns / 1ps

module divider #(
    parameter WIDTH = 32
)(
    input  wire       clk,
    input  wire       rst,
    input  wire [WIDTH-1:0] x,   // 被除数 dividend
    input  wire [WIDTH-1:0] y,   // 除数   divisor
    input  wire       start,
    output reg  [WIDTH-1:0] z,   // 商   quotient
    output reg  [WIDTH-1:0] r,   // 余数 remainder
    output reg        busy
);

    // 有符号顺序除法器（恢复余数法，magnitude 法 + RISC-V 语义）：
    //   合并寄存器 acc = { 余数[WIDTH:0], 商[WIDTH-1:0] }，共 2*WIDTH+1 位。
    //   每周期左移一位、试减除数；WIDTH 次后按符号恢复商与余数。
    //   处理除零：商=全1，余数=被除数（RISC-V 规定）。
    localparam AW = 2*WIDTH + 1;
    localparam CW = $clog2(WIDTH) + 1;

    reg  [AW-1:0]     acc;
    reg  [WIDTH-1:0]  dvs;       // 除数(绝对值)
    reg  [CW-1:0]     cnt;
    reg               sq, sr;    // 商/余数 符号
    reg               dz;        // 除零标志
    reg  [WIDTH-1:0]  x_r;       // 原始被除数(用于除零时的余数)

    wire [WIDTH-1:0]  x_mag = x[WIDTH-1] ? (~x + 1'b1) : x;
    wire [WIDTH-1:0]  y_mag = y[WIDTH-1] ? (~y + 1'b1) : y;

    // 试商：acc 左移一位后，取高 WIDTH+1 位余数与除数比较
    wire [AW-1:0]     sh    = acc << 1;
    wire [WIDTH:0]    remh  = sh[AW-1:WIDTH];
    wire              ge    = (remh >= {1'b0, dvs});
    wire [WIDTH:0]    rsub  = remh - {1'b0, dvs};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy <= 1'b0;
            cnt  <= {CW{1'b0}};
            z    <= {WIDTH{1'b0}};
            r    <= {WIDTH{1'b0}};
        end else if (start & ~busy) begin
            x_r  <= x;
            dvs  <= y_mag;
            acc  <= {{(WIDTH+1){1'b0}}, x_mag};
            sq   <= x[WIDTH-1] ^ y[WIDTH-1];
            sr   <= x[WIDTH-1];
            dz   <= (y == {WIDTH{1'b0}});
            cnt  <= WIDTH[CW-1:0];
            busy <= 1'b1;
        end else if (busy) begin
            if (dz) begin
                z    <= {WIDTH{1'b1}};       // 除零：商全 1
                r    <= x_r;                 // 除零：余数 = 被除数
                busy <= 1'b0;
            end else if (cnt == {CW{1'b0}}) begin
                z    <= sq ? (~acc[WIDTH-1:0]        + 1'b1) : acc[WIDTH-1:0];
                r    <= sr ? (~acc[2*WIDTH-1:WIDTH]  + 1'b1) : acc[2*WIDTH-1:WIDTH];
                busy <= 1'b0;
            end else begin
                acc <= ge ? {rsub, sh[WIDTH-1:1], 1'b1} : sh;
                cnt <= cnt - 1'b1;
            end
        end
    end

endmodule
