# miniRV 单周期 CPU —— B组 数据通路表

> B组 = Demo示例（绿）8条 + B组选做（橙）18条 = **26条指令**
> 描述每条指令在数据通路中各关键部件的**数据来源/去向**。`IN.inst` 指当前指令字。

## 各部件固定输入（与指令无关）

| 部件 | 端口 | 来源 |
|---|---|---|
| RF   | `rR1` | `IN.inst[19:15]` (rs1) |
| RF   | `rR2` | `IN.inst[24:20]` (rs2) |
| RF   | `wR`  | `IN.inst[11:7]`  (rd) |
| SEXT | `imm` | `IN.inst[31:7]`（按 sext_op 选取立即数字段） |
| ALU  | `a`   | MUX(alua_sel)：`RF.rD1`（B组无需 PC 作为 ALU 输入） |
| ALU  | `b`   | MUX(alub_sel)：`RF.rD2` 或 `SEXT.ext` |
| NPC  | `pc`  | `PC.pc`；`offset`=`SEXT.ext`；`br`=`ALU.br` |
| PC   | `npc` | `NPC.npc` |
| MREQ | `ram_addr` | `ALU.c`（仅 LW 使用） |

---

## 一、Demo 示例指令（绿色）— 8条

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| ADDI | RF.rD1 | SEXT.ext(I) | 运算(rs1+imm) | pc+4 | ALU.c | WB_ALU |
| ORI  | RF.rD1 | SEXT.ext(I) | 运算(rs1\|imm) | pc+4 | ALU.c | WB_ALU |
| SLLI | RF.rD1 | SEXT.ext(I) | 运算(rs1<<shamt) | pc+4 | ALU.c | WB_ALU |
| LW   | RF.rD1 | SEXT.ext(I) | 访存地址 | pc+4 | MEXT.ext | WB_RAM |
| BEQ  | RF.rD1 | RF.rD2     | 比较(br: EQ) | br?pc+off:pc+4 | - | - |
| BNE  | RF.rD1 | RF.rD2     | 比较(br: NE) | br?pc+off:pc+4 | - | - |
| LUI  | -      | -          | - | pc+4 | SEXT.ext(U) | WB_EXT |
| JAL  | -      | -          | - | pc+offset(J) | NPC.pc4 | WB_PC4 |

---

## 二、B组选做指令（橙色）— 18条

### R 型乘除法（多周期）opcode=`0110011` funct7=`0000001`

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel | 多周期 |
|---|---|---|---|---|---|---|---|
| MUL   | RF.rD1 | RF.rD2 | rs1×rs2[31:0] | pc+4 | ALU.c | WB_ALU | is_mul=1, busy |
| MULH  | RF.rD1 | RF.rD2 | rs1×rs2[63:32] (有符号) | pc+4 | ALU.c | WB_ALU | is_mul=1, busy |
| MULHU | RF.rD1 | RF.rD2 | rs1×rs2[63:32] (无符号) | pc+4 | ALU.c | WB_ALU | is_mul=1, busy |
| DIV   | RF.rD1 | RF.rD2 | rs1÷rs2 商 (有符号) | pc+4 | ALU.c | WB_ALU | is_div=1, busy |
| DIVU  | RF.rD1 | RF.rD2 | rs1÷rs2 商 (无符号) | pc+4 | ALU.c | WB_ALU | is_div=1, busy |
| REM   | RF.rD1 | RF.rD2 | rs1÷rs2 余 (有符号) | pc+4 | ALU.c | WB_ALU | is_div=1, busy |
| REMU  | RF.rD1 | RF.rD2 | rs1÷rs2 余 (无符号) | pc+4 | ALU.c | WB_ALU | is_div=1, busy |

> 乘除多周期握手：译码时置 `is_mul`/`is_div` → `mul_div_flag` 维持 → `multiplier`/`divider` 的 `busy` 拉高期间取指暂停（inst=NOP）→ `busy` 撤销后 `ALU.c` 写回 rd。

### R 型比较/逻辑

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| SLT  | RF.rD1 | RF.rD2 | (rs1<rs2 有符号)?1:0 | pc+4 | ALU.c | WB_ALU |
| SLTU | RF.rD1 | RF.rD2 | (rs1<rs2 无符号)?1:0 | pc+4 | ALU.c | WB_ALU |
| OR   | RF.rD1 | RF.rD2 | rs1\|rs2 | pc+4 | ALU.c | WB_ALU |
| AND  | RF.rD1 | RF.rD2 | rs1&rs2 | pc+4 | ALU.c | WB_ALU |

### I 型比较/逻辑

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| SLTI  | RF.rD1 | SEXT.ext(I) | (rs1<sext(imm) 有符号)?1:0 | pc+4 | ALU.c | WB_ALU |
| SLTIU | RF.rD1 | SEXT.ext(I) | (rs1<sext(imm) 无符号)?1:0 | pc+4 | ALU.c | WB_ALU |
| ANDI  | RF.rD1 | SEXT.ext(I) | rs1&sext(imm) | pc+4 | ALU.c | WB_ALU |

### 分支指令（rf_we=0, sext=B, npc_op=BRA）

| 指令 | ALU.a | ALU.b | ALU.c/br 用途 | NPC 下条PC | 写回 RF.wD | alu_op |
|---|---|---|---|---|---|---|
| BLT  | RF.rD1 | RF.rD2 | 比较有符号小于 | br?pc+off:pc+4 | - | LT  |
| BGE  | RF.rD1 | RF.rD2 | 比较有符号≥ | br?pc+off:pc+4 | - | GE  |
| BLTU | RF.rD1 | RF.rD2 | 比较无符号小于 | br?pc+off:pc+4 | - | LTU |
| BGEU | RF.rD1 | RF.rD2 | 比较无符号≥ | br?pc+off:pc+4 | - | GEU |

---

## 三、B组综合：多路选择器与控制信号

| MUX | 选择信号 | 输入源 | 何时选中 |
|---|---|---|---|
| ALU-A | `alua_sel` | RS1: RF.rD1 | 全部（B组无 AUIPC，不需 PC） |
| ALU-B | `alub_sel` | RS2: RF.rD2 / EXT: SEXT.ext | RS2 用于 R 型（含乘除）+所有分支；EXT 用于 I 型+LW |
| 写回  | `rf_wsel` | ALU: ALU.c / RAM: MEXT.ext / PC4: NPC.pc4 / EXT: SEXT.ext | ALU=R型+I型; RAM=LW; PC4=JAL; EXT=LUI |
| NPC   | `npc_op` | PC4 / BRA / JMP | BRA=BEQ/BNE/BLT/BGE/BLTU/BGEU; JMP=JAL; 其余 PC4 |
| SEXT  | `sext_op` | I / B / U / J | I=I型+ADDI/ORI/SLLI/LW; B=所有分支; U=LUI; J=JAL |

### 乘除多周期流程

```
IF: 取指 → ID: 译码(is_mul/is_div=1) → mul_div_flag=1
  → multiplier/divider: start=1, busy=1
  → 取指暂停(inst=NOP)直到 busy=0
  → WB: rf_we=1, rf_wD=ALU.c (mul_div_flag & !busy)
```
