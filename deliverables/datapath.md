# miniRV 单周期 CPU —— 完整数据通路图

## 图形化数据通路图（推荐）

见同目录下 [`datapath.svg`](./datapath.svg)，用浏览器直接打开即可查看/导出为图片。
该图由综合后的数据通路表图形化而来，与 `cpu_core.v` 的实际连线一致：
IF(PC→Inst_ROM→NPC)、ID(inst 译码 / Controller / RF / SEXT)、EX(ALU-A/B 两个 MUX + ALU 含乘除)、
MEM(MREQ→Data_RAM→MEXT)、WB(4:1 写回 MUX → RF.wD)，控制器信号以红色虚线标注。

![miniRV 数据通路图](./datapath.svg)

## Mermaid 框图（可在支持 Mermaid 的 Markdown 查看器 / VS Code 插件中渲染）

```mermaid
flowchart LR
    PC[PC 程序计数器] -->|pc| IROM[Inst_ROM 指令存储器]
    IROM -->|inst| ID{{指令译码 IN.inst}}

    %% 立即数 & 寄存器堆
    ID -->|inst 31:7| SEXT[SEXT 立即数扩展]
    ID -->|rs1 19:15| RF[RF 寄存器堆]
    ID -->|rs2 24:20| RF
    ID -->|rd 11:7| RF

    %% 控制器
    ID -->|opcode/funct3/funct7| CU[Controller 控制器]

    %% ALU 输入 MUX
    RF -->|rD1| MA(( alua_sel ))
    PC -->|pc| MA
    RF -->|rD2| MB(( alub_sel ))
    SEXT -->|ext| MB
    MA -->|a| ALU[ALU 含乘除]
    MB -->|b| ALU

    %% 访存
    ALU -->|c=地址| MREQ[MREQ 访存请求]
    RF -->|rD2=写数据| MREQ
    MREQ -->|读/写请求| DRAM[Data_RAM 数据存储器]
    DRAM -->|rdata| MEXT[MEXT 读数据扩展]

    %% 写回 MUX
    ALU -->|c| WB(( rf_wsel ))
    MEXT -->|ext| WB
    NPC -->|pc4| WB
    SEXT -->|ext| WB
    WB -->|wD| RF

    %% 取指路径 NPC
    PC -->|pc| NPC[NPC 下条PC]
    SEXT -->|offset| NPC
    ALU -->|c / br| NPC
    NPC -->|npc| PC

    CU -.控制信号.-> SEXT & ALU & MREQ & MEXT & NPC & RF & MA & MB & WB
```

## ASCII 数据通路总览

```
                    +-------------------- npc_op / br ----------------+
                    v                                                 |
  +----+   pc   +-------+  npc  +----+                              +-----+
  | PC |------->|  NPC  |------>| PC |        offset(SEXT.ext) ---->| NPC |
  +----+        +-------+       +----+        aluc(ALU.c) --------->|     |
     | pc                                                          +-----+
     v
 +----------+ inst  +-------------------------------------------------+
 | Inst_ROM |------>|  IN.inst  (opcode/funct3/funct7 -> Controller)  |
 +----------+       +---+-----------+-----------+---------------------+
                        | 19:15     | 24:20     | 31:7      | 11:7
                        v rs1       v rs2       v imm       v rd
                      +---------------------+  +------+
                      |         RF          |  | SEXT |
                      | rD1   rD2      wD<--+  +--+---+
                      +--+-----+--------^   |     | ext
                    rD1 |  rD2 |        |   |     |
        pc --\         |      |         |   |     +--------------------+
              \  alua  |      |  alub   |   |                          |
   (alua_sel)  [MUX]<--+      +->[MUX]<-+---+  (alub_sel)              |
                 | a              | b                                 |
                 v                v                                   |
              +--------------------------+                            |
              |          ALU (含乘/除)     |  br --> NPC               |
              +------+-------------+-------+                            |
                 c   |             | c (地址)                           |
                     |             v                                   |
                     |        +--------+  wdata(RF.rD2)  +----------+   |
                     |        |  MREQ  |---------------->| Data_RAM |   |
                     |        +--------+  <--rdata------ +----+-----+   |
                     |                                        |         |
                     |                                     +------+     |
                     |                                     | MEXT |     |
                     |                                     +--+---+     |
                     |   c        MEXT.ext   NPC.pc4   SEXT.ext (LUI)   |
                     +-----\        |            |         |           /
                            \       v            v         v          /
                      (rf_wsel) [====== 4:1 MUX ======] --> RF.wD ----+
```

## 关键多路选择器（MUX）与控制来源

| MUX | 选择信号 | 输入 0 | 输入 1 | 说明 |
|---|---|---|---|---|
| ALU-A | `alua_sel` | `RF.rD1` | `PC.pc` | AUIPC 用 PC |
| ALU-B | `alub_sel` | `RF.rD2` | `SEXT.ext` | I/S/U 型用立即数 |
| 写回  | `rf_wsel`  | 4 选 1：ALU.c / MEXT.ext / NPC.pc4 / SEXT.ext | | 见数据通路表 |
| 下条PC| `npc_op`   | 4 选 1：pc4 / (rs1+imm)&~1 / (br?pc+off:pc4) / pc+off | | PC4/JALR/BRA/JMP |
