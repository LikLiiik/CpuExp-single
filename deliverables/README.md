# miniRV 单周期 CPU 整合实现 —— 说明与验证

本目录是本次实验（miniRV / RV32I 单周期 CPU，A组+B组全部指令整合版）的交付文档。
源码修改位于 `../miniRV_basic_ego1/miniRV_basic/src/rtl/`。

## 交付物清单
- `control_table.md` —— 控制信号取值表（全部 44 条指令：37 基础 + 7 乘除）
- `datapath_table.md` —— 数据通路表（各部件数据来源/去向）
- `datapath.md` —— 完整单周期 CPU 数据通路图（Mermaid + ASCII）
- 本文件 —— 实现要点与 Basic Trace 验证步骤

## 已完成的源码修改（8 处）

| 文件 | 改动 |
|---|---|
| `defines.vh` | 补全 ALU 运算码（SUB/AND/XOR/SRL/SRA/SLT/SLTU/LT/GE/LTU/GEU/乘除7条）、`EXT_S`、`NPC_JALR` |
| `SEXT.v` | 新增 S 型立即数扩展 |
| `NPC.v` | 新增 `aluc` 输入与 `NPC_JALR` 分支（JALR 目标 = (rs1+imm)&~1） |
| `ALU.v` | 运算 case 补全 SUB/AND/XOR/SRL/SRA/SLT/SLTU；br 补全 LT/GE/LTU/GEU；乘除 flag/busy 使能；div 实例改传原始操作数 |
| `Controller.v` | 译码全部 37+7 指令，生成所有控制信号 |
| `MREQ.v` | 补全 SB/SH 写使能与写数据、加载读对齐 |
| `MEXT.v` | 补全 LB/LBU/LH/LHU 字节/半字读扩展 |
| `cpu_core.v` | `MREQ.ram_wdata` 接 `rf_rd2`；`NPC` 增连 `.aluc(alu_c)` |
| `multiplier.v` | 实现有符号顺序乘法器（移位-相加，magnitude 法，多周期 busy） |
| `divider.v` | 实现有符号顺序除法器（恢复余数法，magnitude 法 + RISC-V 除零/溢出语义） |

> 未改动 `cpu_core.v` 中 `Your CPU ends here` 之后的 `RUN_TRACE` 调试块与
> `/* verilator public */` 注释（Trace 框架依赖它们）。

## 实现要点

- **JALR**：ALU 算 `rs1+imm`，经新增的 `NPC.aluc` 端口清最低位得目标；rd 写 `pc+4`。
- **存储写数据**：模板原将 `MREQ.ram_wdata` 接死 `32'h0`，已改接 `rf_rd2`。
- **乘除多周期握手**：译码置 `is_mul/is_div` → `mul_div_flag` 维持 → `multiplier/divider`
  的 `busy` 拉高期间取指暂停（inst=NOP，ALU 用 `op_r` 锁存的运算码选结果）→ `busy`
  撤销时把 `ALU.c` 写回。乘法用有符号乘法器（无符号 MULHU 走 33 位零扩展实例）；
  除法在部件内部取绝对值运算、按符号恢复，并处理除零（商全 1、余数=被除数）。

## Basic Trace 验证步骤（需 Linux + Verilator）

本机（Windows）无 Verilator/iverilog，无法直接跑仿真。请在 WSL2 / 实验平台执行：

```bash
# 1. 克隆官方测试框架
git clone https://gitee.com/hitsz-cslab/cdp-tests.git
cd cdp-tests

# 2. 拷入你的 RTL（只拷源码，勿拷 ip/ 目录里的 IP 核）
cp <本工程>/miniRV_basic_ego1/miniRV_basic/src/rtl/*.v      mySoC/
cp <本工程>/miniRV_basic_ego1/miniRV_basic/src/rtl/defines.vh mySoC/
#   注意：mySoC/ 里不要放 ip/DRAM、ip/IROM（框架用 vsrc/ram.v 替代）

# 3. 编译并运行
make
make run TEST=add          # 跑单个用例
python3 run_all_tests.py   # 批量跑全部用例
```

- 框架用 `bin/*.bin` 初始化内存，让 C 语言 golden 模型与你的 CPU 逐拍比对
  `debug_wb_*` / `debug_mem_*`；不一致会立即停下并打印 左(你的)/右(golden) 对比。
- 失败时用 **Surfer** 打开生成的 `.vcd`，加载 `sim_simple.surf.ron` 看波形定位。
- `RUN_TRACE` 宏由 `make` 在编译时定义，故 `defines.vh` 中保持其注释状态即可。

### 建议的分组验证顺序
1. `add` 类（R/I 型算术逻辑）→ 2. `branch`（分支）→ 3. `load`/`store`（访存，
   注意对齐与字节/半字扩展）→ 4. `jal/jalr`（跳转链接）→ 5. `mul_div`（乘除，B 组进阶）。

## ✅ Basic Trace 验证结果（已在 WSL Ubuntu + Verilator 5.020 实测）

用官方 `cdp-tests` 框架跑全部用例，**44/45 通过**：

```
Passed (44): add addi and andi auipc beq bge bgeu blt bltu bne
             div divu jal jalr lb lbu lh lhu lui lw
             mul mulh mulhu or ori rem remu sb sh
             sll slli slt slti sltiu sltu sra srai srl srli
             sub sw xor xori
Failed  (1): start
```

- **全部 44 条指令级用例通过**（含 R/I/S/B/U/J 型 + M 扩展乘除法，乘除多周期时序、
  MULH/REM 符号、除零/溢出、访存对齐与扩展均验证正确）。
- `start` **不是指令级 Trace 用例**，而是下板综合演示程序：它一开始就 `sw` 到七段数码管
  外设 `0xffff2000`(DIGLED)、并用 `wait_1s` 延时。而差分测试的 golden model 只映射了
  `MONITOR@0x80000000` 与 `Digit@0xFFFFF000`、内存仅 64KB，无法模拟该地址外设，故其
  自身 `mem_store` 越界断言崩溃。**这是测试范围/框架问题，非 CPU 缺陷**，需在真实 FPGA 上验证。

### 验证中发现并修复的 2 个真实 bug（靠 Trace 差分定位）
1. **存储写数据约定**：golden 的 `debug_mem_wdata = rs2 原值`（不移位）。原实现把字节/半字
   复制后送上总线，`debug_mem_wdata` 比对失败。→ 改 `MREQ.v`：写数据总线保持 rs2 原值，
   字节位置只由写使能 `da_wen` 决定。
2. **字节道对齐**：框架 DRAM 按 `mem[lane]<=dina[lane]` 写，需要写数据落在正确字节道，
   否则 `sb/sh` 后再 `load` 回来的值错。但该数据又与 `debug_mem_wdata` 是同一根信号。
   → 在存储器包装层 `Data_RAM.v` 解耦：总线送原值供 trace，DRAM 入口按写使能把低字节/
   低半字复制到目标道（对真实 Xilinx BRAM 同样成立）。

### 复现命令（WSL Ubuntu）
```bash
sudo apt-get install -y verilator make g++          # Verilator 5.x
git clone https://gitee.com/hitsz-cslab/cdp-tests.git && cd cdp-tests
cp <本工程>/miniRV_basic/src/rtl/*.v mySoC/          # 只拷 RTL，不拷 ip/
cp <本工程>/miniRV_basic/src/rtl/defines.vh mySoC/
make build && python3 run_all_tests.py
