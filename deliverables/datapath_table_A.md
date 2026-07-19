# miniRV 单周期 CPU —— A组 数据通路表

> A组 = Demo示例（绿）8条 + A组必做（蓝）18条 = **26条指令**
> 描述每条指令在数据通路中各关键部件的**数据来源/去向**。`IN.inst` 指当前指令字。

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

---

## 一、Demo 示例指令（绿色）— 8条

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD 来源 | rf_wsel |
|---|---|---|---|---|---|---|
| ADDI | RF.rD1 | SEXT.ext(I) | 运算结果(rs1+imm) | pc+4 | ALU.c | WB_ALU |
| ORI  | RF.rD1 | SEXT.ext(I) | 运算结果(rs1\|imm) | pc+4 | ALU.c | WB_ALU |
| SLLI | RF.rD1 | SEXT.ext(I) | 运算结果(rs1<<shamt) | pc+4 | ALU.c | WB_ALU |
| LW   | RF.rD1 | SEXT.ext(I) | 访存地址(rs1+imm) | pc+4 | MEXT.ext | WB_RAM |
| BEQ  | RF.rD1 | RF.rD2     | 比较(产生br: EQ) | br?pc+offset:pc+4 | (不写回) | - |
| BNE  | RF.rD1 | RF.rD2     | 比较(产生br: NE) | br?pc+offset:pc+4 | (不写回) | - |
| LUI  | -      | -          | - | pc+4 | SEXT.ext(U) | WB_EXT |
| JAL  | -      | -          | - | pc+offset(J) | NPC.pc4 (pc+4) | WB_PC4 |

---

## 二、A组必做指令（蓝色）— 18条

### R 型算术/逻辑/移位

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| ADD | RF.rD1 | RF.rD2 | rs1+rs2 | pc+4 | ALU.c | WB_ALU |
| SUB | RF.rD1 | RF.rD2 | rs1-rs2 | pc+4 | ALU.c | WB_ALU |
| SLL | RF.rD1 | RF.rD2 | rs1<<rs2[4:0] | pc+4 | ALU.c | WB_ALU |
| SRL | RF.rD1 | RF.rD2 | rs1>>rs2[4:0] (逻辑) | pc+4 | ALU.c | WB_ALU |
| SRA | RF.rD1 | RF.rD2 | rs1>>rs2[4:0] (算术) | pc+4 | ALU.c | WB_ALU |
| XOR | RF.rD1 | RF.rD2 | rs1^rs2 | pc+4 | ALU.c | WB_ALU |

### I 型算术/逻辑/移位

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| XORI | RF.rD1 | SEXT.ext(I) | rs1^sext(imm) | pc+4 | ALU.c | WB_ALU |
| SRLI | RF.rD1 | SEXT.ext(I) | rs1>>shamt (逻辑) | pc+4 | ALU.c | WB_ALU |
| SRAI | RF.rD1 | SEXT.ext(I) | rs1>>shamt (算术) | pc+4 | ALU.c | WB_ALU |

### 加载指令（alu_op=ADD, rf_wsel=WB_RAM）

| 指令 | ALU.a | ALU.b | ALU.c 用途 | 写回 RF.wD | MEXT 扩展方式 |
|---|---|---|---|---|---|
| LB  | RF.rD1 | SEXT.ext(I) | 访存地址 | MEXT.ext | 符号扩展字节 |
| LH  | RF.rD1 | SEXT.ext(I) | 访存地址 | MEXT.ext | 符号扩展半字 |
| LBU | RF.rD1 | SEXT.ext(I) | 访存地址 | MEXT.ext | 零扩展字节 |
| LHU | RF.rD1 | SEXT.ext(I) | 访存地址 | MEXT.ext | 零扩展半字 |

> 所有加载指令 NPC 下条PC = pc+4。

### 存储指令（alu_op=ADD, rf_we=0, sext=S）

| 指令 | ALU.a | ALU.b | ALU.c 用途 | MREQ.ram_wdata | ram_wop | 说明 |
|---|---|---|---|---|---|---|
| SB | RF.rD1 | SEXT.ext(S) | 访存地址 | RF.rD2 | B (`0001`<<offset) | 写 rs2[7:0] |
| SH | RF.rD1 | SEXT.ext(S) | 访存地址 | RF.rD2 | H (`0011`/`1100`)   | 写 rs2[15:0] |
| SW | RF.rD1 | SEXT.ext(S) | 访存地址 | RF.rD2 | W (`1111`)           | 写 rs2[31:0] |

> 所有存储指令 NPC 下条PC = pc+4，不写回 RF。

### U 型（AUIPC）— alua=PC, alub=EXT, sext=U

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| AUIPC | PC.pc | SEXT.ext(U) | pc+imm<<12 | pc+4 | ALU.c | WB_ALU |

### J 型（JALR）— rf_wsel=WB_PC4

| 指令 | ALU.a | ALU.b | ALU.c 用途 | NPC 下条PC | 写回 RF.wD | rf_wsel |
|---|---|---|---|---|---|---|
| JALR | RF.rD1 | SEXT.ext(I) | rs1+imm (地址) | (rs1+imm)&~1 | NPC.pc4 (pc+4) | WB_PC4 |

---

## 三、A组综合：多路选择器与控制信号

| MUX | 选择信号 | 输入源 | 何时选中 |
|---|---|---|---|
| ALU-A | `alua_sel` | RS1: RF.rD1 / PC: PC.pc | PC 仅用于 AUIPC |
| ALU-B | `alub_sel` | RS2: RF.rD2 / EXT: SEXT.ext | RS2 用于 R 型 + BEQ/BNE；EXT 用于 I 型/加载/存储/AUIPC/JALR |
| 写回  | `rf_wsel` | ALU: ALU.c / RAM: MEXT.ext / PC4: NPC.pc4 / EXT: SEXT.ext | ALU=R型+I型+AUIPC; RAM=加载; PC4=JAL+JALR; EXT=LUI |
| NPC   | `npc_op` | PC4 / JALR / BRA / JMP | BRA=BEQ/BNE; JMP=JAL; JALR=JALR; 其余 PC4 |
| SEXT  | `sext_op` | I / S / B / U / J | I=I型+加载+JALR; S=存储; B=BEQ/BNE; U=LUI+AUIPC; J=JAL |
