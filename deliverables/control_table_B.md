# miniRV 单周期 CPU —— B组 控制信号取值表

> B组 = Demo示例（绿）8条 + B组选做（橙）18条 = **26条指令**
> 信号编码见 `src/rtl/defines.vh`。`-` 表示无关（don't care）。

## 编码速查（来自 defines.vh）

| 信号 | 取值 |
|---|---|
| `npc_op` | PC4=`00` JALR=`01` BRA=`10` JMP=`11` |
| `rf_wsel` | ALU=`00` RAM=`01` PC4=`10` EXT=`11` |
| `sext_op` | I=`000` S=`001` B=`010` U=`011` J=`100` |
| `alua_sel` | RS1=`0` PC=`1` |
| `alub_sel` | RS2=`0` EXT=`1` |
| `alu_op` | ADD=`00` SUB=`01` AND=`02` OR=`03` XOR=`04` SLL=`05` SRL=`06` SRA=`07` EQ=`08` NE=`09` SLT=`0a` SLTU=`0b` LT=`0c` GE=`0d` LTU=`0e` GEU=`0f` MUL=`10` MULH=`11` MULHU=`12` DIV=`13` DIVU=`14` REM=`15` REMU=`16` |
| `ram_rop` | N=`000` W=`001` B=`010` BU=`011` H=`100` HU=`101` |
| `ram_wop` | N=`0000` B=`0001` H=`0011` W=`1111` |

---

## 一、Demo 示例指令（绿色，模板已实现）— 8条

| 指令 | opcode | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | ram_r | ram_w |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ADDI | 0010011 | 000 | -       | 1 | ALU | I | PC4 | ADD | RS1 | EXT | N | N |
| ORI  | 0010011 | 110 | -       | 1 | ALU | I | PC4 | OR  | RS1 | EXT | N | N |
| SLLI | 0010011 | 001 | 0000000 | 1 | ALU | I | PC4 | SLL | RS1 | EXT | N | N |
| LW   | 0000011 | 010 | -       | 1 | RAM | I | PC4 | ADD | RS1 | EXT | W | N |
| BEQ  | 1100011 | 000 | -       | 0 | -   | B | BRA | EQ  | RS1 | RS2 | N | N |
| BNE  | 1100011 | 001 | -       | 0 | -   | B | BRA | NE  | RS1 | RS2 | N | N |
| LUI  | 0110111 | -   | -       | 1 | EXT | U | PC4 | -   | RS1 | -   | N | N |
| JAL  | 1101111 | -   | -       | 1 | PC4 | J | JMP | -   | RS1 | -   | N | N |

---

## 二、B组选做指令（橙色）— 18条

### R 型（乘除法）opcode=`0110011` funct7=`0000001`

| 指令 | funct3 | rf_we | rf_wsel | alu_op | alua | alub | is_mul | is_div | npc_op | sext |
|---|---|---|---|---|---|---|---|---|---|---|
| MUL   | 000 | 1 | ALU | MUL   | RS1 | RS2 | 1 | 0 | PC4 | - |
| MULH  | 001 | 1 | ALU | MULH  | RS1 | RS2 | 1 | 0 | PC4 | - |
| MULHU | 011 | 1 | ALU | MULHU | RS1 | RS2 | 1 | 0 | PC4 | - |
| DIV   | 100 | 1 | ALU | DIV   | RS1 | RS2 | 0 | 1 | PC4 | - |
| DIVU  | 101 | 1 | ALU | DIVU  | RS1 | RS2 | 0 | 1 | PC4 | - |
| REM   | 110 | 1 | ALU | REM   | RS1 | RS2 | 0 | 1 | PC4 | - |
| REMU  | 111 | 1 | ALU | REMU  | RS1 | RS2 | 0 | 1 | PC4 | - |

> 乘除为多周期指令：`is_mul`/`is_div` → `mul_div_flag` 维持 → `busy` 拉高期间取指暂停（inst=NOP）→ `busy` 撤销时 `ALU.c` 写回 rd。

### R 型（比较）opcode=`0110011` funct7=`0000000`

| 指令 | funct3 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | ram_r | ram_w |
|---|---|---|---|---|---|---|---|---|---|---|
| SLT  | 010 | 1 | ALU | - | PC4 | SLT  | RS1 | RS2 | N | N |
| SLTU | 011 | 1 | ALU | - | PC4 | SLTU | RS1 | RS2 | N | N |

### R 型（逻辑）opcode=`0110011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | ram_r | ram_w |
|---|---|---|---|---|---|---|---|---|---|---|---|
| OR  | 110 | 0000000 | 1 | ALU | - | PC4 | OR  | RS1 | RS2 | N | N |
| AND | 111 | 0000000 | 1 | ALU | - | PC4 | AND | RS1 | RS2 | N | N |

### I 型（比较/逻辑）opcode=`0010011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub |
|---|---|---|---|---|---|---|---|---|---|
| SLTI  | 010 | - | 1 | ALU | I | PC4 | SLT  | RS1 | EXT |
| SLTIU | 011 | - | 1 | ALU | I | PC4 | SLTU | RS1 | EXT |
| ANDI  | 111 | - | 1 | ALU | I | PC4 | AND  | RS1 | EXT |

### 分支 opcode=`1100011`（npc_op=BRA, sext=B, alua=RS1, alub=RS2, rf_we=0, ram_rop=N, ram_wop=N）

| 指令 | funct3 | alu_op | 跳转条件 |
|---|---|---|---|
| BLT  | 100 | LT  | rs1 <  rs2 (有符号) |
| BGE  | 101 | GE  | rs1 >= rs2 (有符号) |
| BLTU | 110 | LTU | rs1 <  rs2 (无符号) |
| BGEU | 111 | GEU | rs1 >= rs2 (无符号) |

---

## 三、B组综合（Demo + B组 = 26条指令）

| 信号 | 取值逻辑 |
|---|---|
| `npc_op` | BRA: BEQ/BNE/BLT/BGE/BLTU/BGEU; JMP: JAL; 其余 PC4 |
| `rf_we`  | 除所有分支指令外均为 1 |
| `rf_wsel` | ALU: R型/I型运算; RAM: LW; PC4: JAL; EXT: LUI |
| `sext_op` | I: ADDI/ORI/SLLI/SLTI/SLTIU/ANDI/LW; B: BEQ/BNE/BLT/BGE/BLTU/BGEU; U: LUI; J: JAL |
| `alu_op`  | ADD: ADDI/LW; OR: ORI/OR; SLL: SLLI; EQ: BEQ; NE: BNE; SLT: SLT/SLTI; SLTU: SLTU/SLTIU; AND: AND/ANDI; LT: BLT; GE: BGE; LTU: BLTU; GEU: BGEU; MUL: MUL; MULH: MULH; MULHU: MULHU; DIV: DIV; DIVU: DIVU; REM: REM; REMU: REMU |
| `alua_sel` | RS1: 全部（B组无 AUIPC） |
| `alub_sel` | RS2: R型/所有分支; EXT: I型/LW; -: LUI/JAL |
| `is_mul`  | MUL/MULH/MULHU |
| `is_div`  | DIV/DIVU/REM/REMU |
| `ram_rop` | W: LW; N: 其余 |
| `ram_wop` | N: 全部（B组无存储指令） |
