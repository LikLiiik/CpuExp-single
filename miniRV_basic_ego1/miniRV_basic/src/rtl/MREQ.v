`timescale 1ns / 1ps

`include "defines.vh"

module MREQ (
    input  wire [31:0]  ram_addr,

    input  wire [ 2:0]  ram_rop,
    output reg  [ 3:0]  da_ren,
    output wire [31:0]  da_addr,

    input  wire [ 3:0]  ram_wop,
    input  wire [31:0]  ram_wdata,
    output reg  [ 3:0]  da_wen,
    output reg  [31:0]  da_wdata
);

    wire [1:0] offset = ram_addr[1:0];

    assign da_addr = ram_addr;

    // 产生写访存请求（da_wen、da_wdata）
    always @(*) begin
        // default value
        da_wen   = 4'h0;
        da_wdata = ram_wdata;

        case (ram_wop)
            `RAM_WE_B:                                  // sb
                // 写数据总线送 rs2 原值(da_wdata默认=ram_wdata)，字节位置由写使能da_wen决定
                da_wen = 4'b0001 << offset;
            `RAM_WE_H:                                  // sh
                // 半字对齐(offset[0]==0)时才写，写使能按offset[1]选高/低半字
                if (offset[0] == 1'b0)
                    da_wen = offset[1] ? 4'b1100 : 4'b0011;
            `RAM_WE_W:                                  // sw
                if (offset == 2'h0) begin
                    da_wen   = ram_wop;
                end
        endcase
    end

    // 产生读访存请求（da_ren）
    always @(*) begin
        if (ram_rop != `RAM_EXT_N) begin
            case (ram_rop)
                // 根据访存指令类型，判断偏移量offset是否满足对齐条件（字节对齐、半字对齐），
                // 只有在对齐时才能访存
                `RAM_EXT_B,
                `RAM_EXT_BU: da_ren = 4'hF;                                          // lb/lbu: 任意对齐
                `RAM_EXT_H,
                `RAM_EXT_HU: da_ren = (offset[0] == 1'b0) ? 4'hF : 4'h0;             // lh/lhu: 半字对齐
                default    : da_ren = (offset == 2'h0)    ? 4'hF : 4'h0;             // lw:    字对齐
            endcase
        end else
            da_ren = 4'h0;
    end

endmodule
