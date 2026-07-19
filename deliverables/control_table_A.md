# miniRV 单周期 CPU —— A组 控制信号取值表

> A组 = Demo示例（绿）8条 + A组必做（蓝）18条 = **26条指令**
> 信号编码见 `src/rtl/defines.vh`。`-` 表示无关（don't care）。

## 编码速查（来自 defines.vh）

| 信号 | 取值 |
|---|---|
| `npc_op` | PC4=`00` JALR=`01` BRA=`10` JMP=`11` |
| `rf_wsel` | ALU=`00` RAM=`01` PC4=`10` EXT=`11` |
| `sext_op` | I=`000` S=`001` B=`010` U=`011` J=`100` |
| `alua_sel` | RS1=`0` PC=`1` |
| `alub_sel` | RS2=`0` EXT=`1` |
| `alu_op` | ADD=`00` SUB=`01` AND=`02` OR=`03` XOR=`04` SLL=`05` SRL=`06` SRA=`07` EQ=`08` NE=`09` SLT=`0a` SLTU=`0b` LT=`0c` GE=`0d` LTU=`0e` GEU=`0f` |
| `ram_rop` | N=`000` W=`001` B=`010` BU=`011` H=`100` HU=`101` |
| `ram_wop` | N=`0000` B=`0001` H=`0011` W=`1111` |

---

## 一、Demo 示例指令（绿色，模板已实现）— 8条

### R 型算术逻辑 — Demo 无

### I 型（算术/逻辑）opcode=`0010011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub |
|---|---|---|---|---|---|---|---|---|---|
| ADDI  | 000 | -       | 1 | ALU | I | PC4 | ADD  | RS1 | EXT |
| ORI   | 110 | -       | 1 | ALU | I | PC4 | OR   | RS1 | EXT |
| SLLI  | 001 | 0000000 | 1 | ALU | I | PC4 | SLL  | RS1 | EXT |

### 加载 opcode=`0000011`

| 指令 | funct3 | ram_rop | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub |
|---|---|---|---|---|---|---|---|---|---|
| LW | 010 | W | 1 | RAM | I | PC4 | ADD | RS1 | EXT |

### 分支 opcode=`1100011`

| 指令 | funct3 | npc_op | alu_op | alua | alub | rf_we | sext | 跳转条件 |
|---|---|---|---|---|---|---|---|---|
| BEQ | 000 | BRA | EQ | RS1 | RS2 | 0 | B | rs1 == rs2 |
| BNE | 001 | BRA | NE | RS1 | RS2 | 0 | B | rs1 != rs2 |

### U / J 型

| 指令 | opcode | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | 说明 |
|---|---|---|---|---|---|---|---|---|---|
| LUI | 0110111 | 1 | EXT | U | PC4  | -   | RS1 | -   | rd = imm << 12 |
| JAL | 1101111 | 1 | PC4 | J | JMP  | -   | RS1 | -   | rd=pc+4, pc=pc+imm |

---

## 二、A组必做指令（蓝色）— 18条

### R 型（算术/逻辑）opcode=`0110011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | ram_r | ram_w | is_mul | is_div |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ADD  | 000 | 0000000 | 1 | ALU | - | PC4 | ADD  | RS1 | RS2 | N | N | 0 | 0 |
| SUB  | 000 | 0100000 | 1 | ALU | - | PC4 | SUB  | RS1 | RS2 | N | N | 0 | 0 |
| SLL  | 001 | 0000000 | 1 | ALU | - | PC4 | SLL  | RS1 | RS2 | N | N | 0 | 0 |
| SRL  | 101 | 0000000 | 1 | ALU | - | PC4 | SRL  | RS1 | RS2 | N | N | 0 | 0 |
| SRA  | 101 | 0100000 | 1 | ALU | - | PC4 | SRA  | RS1 | RS2 | N | N | 0 | 0 |
| XOR  | 100 | 0000000 | 1 | ALU | - | PC4 | XOR  | RS1 | RS2 | N | N | 0 | 0 |

### I 型（算术/逻辑）opcode=`0010011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub |
|---|---|---|---|---|---|---|---|---|---|
| XORI  | 100 | -       | 1 | ALU | I | PC4 | XOR  | RS1 | EXT |
| SRLI  | 101 | 0000000 | 1 | ALU | I | PC4 | SRL  | RS1 | EXT |
| SRAI  | 101 | 0100000 | 1 | ALU | I | PC4 | SRA  | RS1 | EXT |

### 加载 opcode=`0000011`（alu_op=ADD, sext=I, alua=RS1, alub=EXT, rf_wsel=RAM, rf_we=1）

| 指令 | funct3 | ram_rop |
|---|---|---|
| LB  | 000 | B  (符号扩展字节) |
| LH  | 001 | H  (符号扩展半字) |
| LBU | 100 | BU (零扩展字节) |
| LHU | 101 | HU (零扩展半字) |

### 存储 opcode=`0100011`（alu_op=ADD, sext=S, alua=RS1, alub=EXT, rf_we=0）

| 指令 | funct3 | ram_wop | 说明 |
|---|---|---|---|
| SB | 000 | B (`0001`<<offset) | 存字节 |
| SH | 001 | H (`0011`/`1100`) | 存半字 |
| SW | 010 | W (`1111`)       | 存字 |

### U 型

| 指令 | opcode | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | 说明 |
|---|---|---|---|---|---|---|---|---|---|
| AUIPC | 0010111 | 1 | ALU | U | PC4 | ADD | PC | EXT | rd = pc + imm<<12 |

### J 型（JALR）

| 指令 | opcode | funct3 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | 说明 |
|---|---|---|---|---|---|---|---|---|---|---|
| JALR | 1100111 | 000 | 1 | PC4 | I | JALR | ADD | RS1 | EXT | rd=pc+4, pc=(rs1+imm)&~1 |

---

## 三、A组综合（Demo + A组 = 26条指令）

| 信号 | 取值逻辑 |
|---|---|
| `npc_op` | BRA: BEQ/BNE; JMP: JAL; JALR: JALR; 其余 PC4 |
| `rf_we`  | 除 BEQ/BNE/SB/SH/SW 外均为 1 |
| `rf_wsel` | ALU: 所有R/I型运算 + AUIPC; RAM: LB/LH/LW/LBU/LHU; PC4: JAL/JALR; EXT: LUI |
| `sext_op` | I: ADDI/ORI/SLLI/XORI/SRLI/SRAI/LB/LH/LW/LBU/LHU/JALR; S: SB/SH/SW; B: BEQ/BNE; U: LUI/AUIPC; J: JAL |
| `alu_op`  | ADD: ADDI/LB/LH/LW/LBU/LHU/SB/SH/SW/AUIPC/JALR/ADD; SUB: SUB; SLL: SLL/SLLI; SRL: SRL/SRLI; SRA: SRA/SRAI; XOR: XOR/XORI; OR: ORI; EQ: BEQ; NE: BNE |
| `alua_sel` | PC: AUIPC; RS1: 其余 |
| `alub_sel` | RS2: R型/BEQ/BNE; EXT: I型/加载/存储/AUIPC/JALR; -: LUI/JAL |
| `ram_rop` | 按加载指令类型 |
| `ram_wop` | 按存储指令类型 |
