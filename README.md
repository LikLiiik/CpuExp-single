# CpuExp-single — miniRV 单周期 CPU

基于 **miniRV（RV32I 子集）** 指令集实现的单周期 CPU（计算机设计与实践 实验1）。
在 demo 模板（仅 8 条指令）基础上，补全了全部 **37 条基础指令 + 7 条乘除法（M 扩展）**，
并用官方 **Basic Trace** 差分测试框架验证通过。

## 目录结构
```
miniRV_basic_ego1/miniRV_basic/src/   # Vivado 工程源码
    rtl/                              # RTL 源文件（含 IP 核）
    sim/  coe/  xdc/
deliverables/                         # 交付文档
    control_table.md                  # 控制信号取值表
    datapath_table.md                 # 数据通路表
    datapath.md / datapath.svg        # 完整数据通路图
    README.md                         # 实现要点 + Basic Trace 验证说明
数据通路表、控制信号取值表_miniRV - 填写版(v2).xlsx   # 填好的表格
指令速查表_miniRV.xlsx
```

## 实现的模块（`src/rtl/`）
`Controller` 全指令译码 · `ALU`（运算/分支比较/乘除）· `SEXT`（含 S 型）·
`NPC`（含 JALR）· `MREQ`/`MEXT`（访存请求与扩展）· `multiplier`/`divider`
（有符号顺序乘/除法器）· `Data_RAM`（字节道对齐）· `cpu_core` 等。

## 验证结果（Verilator 5.020 + cdp-tests）
**44/45 指令级 Basic Trace 用例全部通过**（R/I/S/B/U/J 型 + 乘除）。
唯一未过的 `start` 是下板综合演示程序（写七段数码管外设、延时循环），
不属于指令级差分测试，需在真实 FPGA 上验证。详见 `deliverables/README.md`。
