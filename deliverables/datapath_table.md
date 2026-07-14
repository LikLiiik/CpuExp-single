# miniRV 单周期 CPU —— 数据通路表（整合版）

> 描述每条（类）指令在数据通路中各关键部件的**数据来源/去向**（与控制信号表互补）。
> 部件端口见各 `.v` 源文件；`IN.inst` 指当前指令字。

## 各部件固定输入（与指令无关）

| 部件 | 端口 | 来源 |
|---|---|---|
| RF   | `rR1` | `IN.inst[19:15]` (rs1) |
| RF   | `rR2` | `IN.inst[24:20]` (rs2) |
| RF   | `wR`  | `IN.inst[11:7]`  (rd) |
| SEXT | `imm` | `IN.inst[31:7]`（按 sext_op 选取立即数字段） |
| ALU  | `a`   | MUX(alua_sel)：`RF.rD1` 或 `PC.pc` |
| ALU  | `b`   | MUX(alub_sel)：`RF.rD2` 或 `SEXT.ext` |
| NPC  | `pc`  | `PC.pc`；`offset`=`SEXT.ext`；`aluc`=`ALU.c`；`br`=`ALU.br` |
| PC   | `npc` | `NPC.npc` |
| MREQ | `ram_addr`  | `ALU.c`（访存地址=rs1+imm） |
| MREQ | `ram_wdata` | `RF.rD2`（存储写数据） |
| MEXT | `din` | `IN.daccess_rdata`；`byte_offs`=`ALU.c[1:0]` |

## 各指令类的数据通路（关键路径）

| 指令类 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD 来源 |
|---|---|---|---|---|---|
| R 型算术逻辑 | RF.rD1 | RF.rD2 | 运算结果 | pc+4 | ALU.c |
| R 型乘除法   | RF.rD1 | RF.rD2 | 乘/除结果(多周期) | pc+4 | ALU.c |
| I 型算术逻辑 | RF.rD1 | SEXT.ext(I) | 运算结果 | pc+4 | ALU.c |
| 加载 LB/LH/LW/LBU/LHU | RF.rD1 | SEXT.ext(I) | 访存地址 | pc+4 | MEXT.ext |
| 存储 SB/SH/SW | RF.rD1 | SEXT.ext(S) | 访存地址 | pc+4 | （不写回） |
| 分支 BEQ…BGEU | RF.rD1 | RF.rD2 | （产生 br） | br? pc+offset : pc+4 | （不写回） |
| LUI   | -   | -   | -            | pc+4        | SEXT.ext(U) |
| AUIPC | PC.pc | SEXT.ext(U) | pc+imm | pc+4        | ALU.c |
| JAL   | -   | -   | -            | pc+offset(J) | NPC.pc4 (pc+4) |
| JALR  | RF.rD1 | SEXT.ext(I) | rs1+imm | (rs1+imm)&~1 | NPC.pc4 (pc+4) |

## 写回选择器 rf_wsel（cpu_core 中的 4 选 1）

| rf_wsel | 来源 | 用于 |
|---|---|---|
| WB_ALU | `ALU.c` | R型/I型算术、AUIPC、乘除 |
| WB_RAM | `MEXT.ext` | 加载指令 |
| WB_PC4 | `NPC.pc4` | JAL、JALR |
| WB_EXT | `SEXT.ext` | LUI |

## 访存/乘除多周期说明

- **访存指令**：EX 阶段 ALU 算出地址 → MREQ 产生总线读/写请求 → 等待
  `daccess_rvalid`/`daccess_wresp` → 加载经 MEXT 扩展后写回。由 `ld_st_flag` 维持状态。
- **乘除指令**：`multiplier`/`divider` 为顺序多周期部件，`start` 脉冲启动、`busy` 拉高，
  期间取指暂停（inst=NOP）、`mul_div_flag` 维持；`busy` 撤销时把 `ALU.c` 写回 rd。
