`timescale 1ns / 1ps

module multiplier #(
    parameter WIDTH = 32
)(
    input  wire        clk,
	input  wire        rst,
	input  wire [WIDTH-1:0] x,
	input  wire [WIDTH-1:0] y,
	input  wire        start,
	output reg  [O_WID-1:0] z,
	output wire        busy
);

	localparam O_WID = 2*WIDTH;
	localparam CW    = $clog2(WIDTH) + 1;

    // 有符号顺序乘法器（移位-相加，magnitude 法）：
    //   在 start 时锁存操作数的绝对值与结果符号，逐位移位相加，
    //   运算期间 busy 拉高（多周期），完成时给出 z 并撤销 busy。
    reg  [CW-1:0]     cnt;
    reg               running;
    reg  [O_WID-1:0]  mcand;    // 被乘数(绝对值)，逐周期左移
    reg  [WIDTH-1:0]  mplier;   // 乘数(绝对值)，逐周期右移
    reg  [O_WID-1:0]  acc;      // 部分积累加器
    reg               sign;     // 结果符号 = x符号 ^ y符号

    wire [WIDTH-1:0]  x_mag = x[WIDTH-1] ? (~x + 1'b1) : x;
    wire [WIDTH-1:0]  y_mag = y[WIDTH-1] ? (~y + 1'b1) : y;

    assign busy = running;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            running <= 1'b0;
            cnt     <= {CW{1'b0}};
            acc     <= {O_WID{1'b0}};
            z       <= {O_WID{1'b0}};
        end else if (start & ~running) begin
            running <= 1'b1;
            cnt     <= WIDTH[CW-1:0];
            acc     <= {O_WID{1'b0}};
            mcand   <= {{WIDTH{1'b0}}, x_mag};
            mplier  <= y_mag;
            sign    <= x[WIDTH-1] ^ y[WIDTH-1];
        end else if (running) begin
            if (cnt == {CW{1'b0}}) begin
                running <= 1'b0;
                z       <= sign ? (~acc + 1'b1) : acc;   // 恢复符号
            end else begin
                if (mplier[0]) acc <= acc + mcand;
                mcand  <= mcand  << 1;
                mplier <= mplier >> 1;
                cnt    <= cnt - 1'b1;
            end
        end
    end

endmodule
