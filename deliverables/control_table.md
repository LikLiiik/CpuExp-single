# miniRV 单周期 CPU —— 控制信号取值表（整合版）

> 信号编码见 `src/rtl/defines.vh`。`-` 表示该信号取值无关（don't care）。
> 绿色示例（demo 已实现）：`ADDI ORI SLLI LW BEQ BNE LUI JAL`。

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

## R 型（算术/逻辑）opcode=`0110011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | ram_r | ram_w | is_mul | is_div |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ADD  | 000 | 0000000 | 1 | ALU | - | PC4 | ADD  | RS1 | RS2 | N | N | 0 | 0 |
| SUB  | 000 | 0100000 | 1 | ALU | - | PC4 | SUB  | RS1 | RS2 | N | N | 0 | 0 |
| SLL  | 001 | 0000000 | 1 | ALU | - | PC4 | SLL  | RS1 | RS2 | N | N | 0 | 0 |
| SLT  | 010 | 0000000 | 1 | ALU | - | PC4 | SLT  | RS1 | RS2 | N | N | 0 | 0 |
| SLTU | 011 | 0000000 | 1 | ALU | - | PC4 | SLTU | RS1 | RS2 | N | N | 0 | 0 |
| XOR  | 100 | 0000000 | 1 | ALU | - | PC4 | XOR  | RS1 | RS2 | N | N | 0 | 0 |
| SRL  | 101 | 0000000 | 1 | ALU | - | PC4 | SRL  | RS1 | RS2 | N | N | 0 | 0 |
| SRA  | 101 | 0100000 | 1 | ALU | - | PC4 | SRA  | RS1 | RS2 | N | N | 0 | 0 |
| OR   | 110 | 0000000 | 1 | ALU | - | PC4 | OR   | RS1 | RS2 | N | N | 0 | 0 |
| AND  | 111 | 0000000 | 1 | ALU | - | PC4 | AND  | RS1 | RS2 | N | N | 0 | 0 |

## R 型（乘除法）opcode=`0110011` funct7=`0000001`

| 指令 | funct3 | rf_we | rf_wsel | alu_op | alua | alub | is_mul | is_div |
|---|---|---|---|---|---|---|---|---|
| MUL   | 000 | 1 | ALU | MUL   | RS1 | RS2 | 1 | 0 |
| MULH  | 001 | 1 | ALU | MULH  | RS1 | RS2 | 1 | 0 |
| MULHU | 011 | 1 | ALU | MULHU | RS1 | RS2 | 1 | 0 |
| DIV   | 100 | 1 | ALU | DIV   | RS1 | RS2 | 0 | 1 |
| DIVU  | 101 | 1 | ALU | DIVU  | RS1 | RS2 | 0 | 1 |
| REM   | 110 | 1 | ALU | REM   | RS1 | RS2 | 0 | 1 |
| REMU  | 111 | 1 | ALU | REMU  | RS1 | RS2 | 0 | 1 |

## I 型（算术/逻辑）opcode=`0010011`

| 指令 | funct3 | funct7 | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub |
|---|---|---|---|---|---|---|---|---|---|
| ADDI  | 000 | -       | 1 | ALU | I | PC4 | ADD  | RS1 | EXT |
| SLLI  | 001 | 0000000 | 1 | ALU | I | PC4 | SLL  | RS1 | EXT |
| SLTI  | 010 | -       | 1 | ALU | I | PC4 | SLT  | RS1 | EXT |
| SLTIU | 011 | -       | 1 | ALU | I | PC4 | SLTU | RS1 | EXT |
| XORI  | 100 | -       | 1 | ALU | I | PC4 | XOR  | RS1 | EXT |
| SRLI  | 101 | 0000000 | 1 | ALU | I | PC4 | SRL  | RS1 | EXT |
| SRAI  | 101 | 0100000 | 1 | ALU | I | PC4 | SRA  | RS1 | EXT |
| ORI   | 110 | -       | 1 | ALU | I | PC4 | OR   | RS1 | EXT |
| ANDI  | 111 | -       | 1 | ALU | I | PC4 | AND  | RS1 | EXT |

## 加载 opcode=`0000011`（地址=rs1+imm，alu_op=ADD, sext=I, alua=RS1, alub=EXT, rf_wsel=RAM, rf_we=1）

| 指令 | funct3 | ram_rop |
|---|---|---|
| LB  | 000 | B  (符号扩展字节) |
| LH  | 001 | H  (符号扩展半字) |
| LW  | 010 | W  (整字) |
| LBU | 100 | BU (零扩展字节) |
| LHU | 101 | HU (零扩展半字) |

## 存储 opcode=`0100011`（地址=rs1+imm，alu_op=ADD, sext=S, alua=RS1, alub=EXT, rf_we=0, 写数据=rs2）

| 指令 | funct3 | ram_wop |
|---|---|---|
| SB | 000 | B (`0001`<<offset) |
| SH | 001 | H (`0011`/`1100`) |
| SW | 010 | W (`1111`) |

## 分支 opcode=`1100011`（npc=BRA, sext=B, alua=RS1, alub=RS2, rf_we=0）

| 指令 | funct3 | alu_op | 跳转条件 |
|---|---|---|---|
| BEQ  | 000 | EQ  | rs1 == rs2 |
| BNE  | 001 | NE  | rs1 != rs2 |
| BLT  | 100 | LT  | rs1 <  rs2 (有符号) |
| BGE  | 101 | GE  | rs1 >= rs2 (有符号) |
| BLTU | 110 | LTU | rs1 <  rs2 (无符号) |
| BGEU | 111 | GEU | rs1 >= rs2 (无符号) |

## U / J 型

| 指令 | opcode | rf_we | rf_wsel | sext | npc_op | alu_op | alua | alub | 说明 |
|---|---|---|---|---|---|---|---|---|---|
| LUI   | 0110111 | 1 | EXT | U | PC4  | -   | RS1 | -   | rd = imm(<<12) |
| AUIPC | 0010111 | 1 | ALU | U | PC4  | ADD | PC  | EXT | rd = pc + imm(<<12) |
| JAL   | 1101111 | 1 | PC4 | J | JMP  | -   | RS1 | -   | rd=pc+4, pc=pc+imm |
| JALR  | 1100111 | 1 | PC4 | I | JALR | ADD | RS1 | EXT | rd=pc+4, pc=(rs1+imm)&~1 |
