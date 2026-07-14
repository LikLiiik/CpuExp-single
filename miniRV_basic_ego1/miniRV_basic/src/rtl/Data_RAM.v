`timescale 1ns / 1ps

`include "defines.vh"

module Data_RAM (
    input  wire         cpu_clk,
    input  wire         cpu_rst,        // high active
    // Interface to CPU
    input  wire [ 3:0]  data_ren,
    input  wire [31:0]  data_addr,
    output reg          data_valid,
    output wire [31:0]  data_rdata,
    input  wire [ 3:0]  data_wen,
    input  wire [31:0]  data_wdata,
    output reg          data_wresp
);

    always @(posedge cpu_clk or posedge cpu_rst) begin
        data_valid <= cpu_rst ? 1'b0 : |data_ren;
        data_wresp <= cpu_rst ? 1'b0 : |data_wen;
    end

    // CPU 送来的写数据是 rs2 原值(供 Trace 的 debug_mem_wdata 比对)。
    // 存储器按字节道写(mem[lane]<=dina[lane])，故此处按写使能把低字节/低半字
    // 复制到目标道；只有被 data_wen 使能的道才真正写入，其余道被忽略。
    reg [31:0] dina_aligned;
    always @(*) begin
        case (data_wen)
            4'b0001, 4'b0010,
            4'b0100, 4'b1000: dina_aligned = {4{data_wdata[ 7:0]}};   // 字节写(sb)
            4'b0011, 4'b1100: dina_aligned = {2{data_wdata[15:0]}};   // 半字写(sh)
            default         : dina_aligned = data_wdata;              // 字写(sw)/读
        endcase
    end

    DRAM U_dram (
        .clka   (cpu_clk),
        .addra  (data_addr[31:2]),
        .douta  (data_rdata),
        .wea    (data_wen),
        .dina   (dina_aligned)
    );

endmodule
