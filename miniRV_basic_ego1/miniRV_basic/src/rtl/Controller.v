`timescale 1ns / 1ps

`include "defines.vh"

module Controller (
    input  wire [ 6:0]  opcode,
    input  wire [ 2:0]  funct3,
    input  wire [ 6:0]  funct7,
    output wire [ 1:0]  npc_op,
    output wire [ 2:0]  sext_op,
    output wire         alua_sel,
    output wire         alub_sel,
    output wire [ 4:0]  alu_op,
    output wire         is_mul,
    output wire         is_div,
    output wire [ 2:0]  ram_r_op,
    output wire [ 3:0]  ram_w_op,
    output wire         rf_we,
    output wire [ 1:0]  rf_wsel
);

    // opcode 分类
    wire OP_R     = (opcode == 7'b0110011);     // R 型 (含乘除)
    wire OP_I     = (opcode == 7'b0010011);     // I 型算术/移位
    wire OP_LOAD  = (opcode == 7'b0000011);     // 加载
    wire OP_STORE = (opcode == 7'b0100011);     // 存储
    wire OP_BRA   = (opcode == 7'b1100011);     // 分支
    wire OP_LUI   = (opcode == 7'b0110111);
    wire OP_AUIPC = (opcode == 7'b0010111);
    wire OP_JAL   = (opcode == 7'b1101111);
    wire OP_JALR  = (opcode == 7'b1100111);

    wire F7_0 = (funct7 == 7'b0000000);
    wire F7_1 = (funct7 == 7'b0100000);
    wire F7_M = (funct7 == 7'b0000001);         // 乘除法

    // ---------------- R 型算术逻辑 ----------------
    wire ADD  = OP_R && (funct3 == 3'b000) && F7_0;
    wire SUB  = OP_R && (funct3 == 3'b000) && F7_1;
    wire SLL  = OP_R && (funct3 == 3'b001) && F7_0;
    wire SLT  = OP_R && (funct3 == 3'b010) && F7_0;
    wire SLTU = OP_R && (funct3 == 3'b011) && F7_0;
    wire XOR  = OP_R && (funct3 == 3'b100) && F7_0;
    wire SRL  = OP_R && (funct3 == 3'b101) && F7_0;
    wire SRA  = OP_R && (funct3 == 3'b101) && F7_1;
    wire OR   = OP_R && (funct3 == 3'b110) && F7_0;
    wire AND  = OP_R && (funct3 == 3'b111) && F7_0;

    // ---------------- R 型乘除法 ----------------
    wire MUL   = OP_R && (funct3 == 3'b000) && F7_M;
    wire MULH  = OP_R && (funct3 == 3'b001) && F7_M;
    wire MULHU = OP_R && (funct3 == 3'b011) && F7_M;
    wire DIV   = OP_R && (funct3 == 3'b100) && F7_M;
    wire DIVU  = OP_R && (funct3 == 3'b101) && F7_M;
    wire REM   = OP_R && (funct3 == 3'b110) && F7_M;
    wire REMU  = OP_R && (funct3 == 3'b111) && F7_M;

    // ---------------- I 型算术逻辑 ----------------
    wire ADDI  = OP_I && (funct3 == 3'b000);
    wire SLLI  = OP_I && (funct3 == 3'b001) && F7_0;
    wire SLTI  = OP_I && (funct3 == 3'b010);
    wire SLTIU = OP_I && (funct3 == 3'b011);
    wire XORI  = OP_I && (funct3 == 3'b100);
    wire SRLI  = OP_I && (funct3 == 3'b101) && F7_0;
    wire SRAI  = OP_I && (funct3 == 3'b101) && F7_1;
    wire ORI   = OP_I && (funct3 == 3'b110);
    wire ANDI  = OP_I && (funct3 == 3'b111);

    // ---------------- 加载 ----------------
    wire LB  = OP_LOAD && (funct3 == 3'b000);
    wire LH  = OP_LOAD && (funct3 == 3'b001);
    wire LW  = OP_LOAD && (funct3 == 3'b010);
    wire LBU = OP_LOAD && (funct3 == 3'b100);
    wire LHU = OP_LOAD && (funct3 == 3'b101);

    // ---------------- 存储 ----------------
    wire SB = OP_STORE && (funct3 == 3'b000);
    wire SH = OP_STORE && (funct3 == 3'b001);
    wire SW = OP_STORE && (funct3 == 3'b010);

    // ---------------- 分支 ----------------
    wire BEQ  = OP_BRA && (funct3 == 3'b000);
    wire BNE  = OP_BRA && (funct3 == 3'b001);
    wire BLT  = OP_BRA && (funct3 == 3'b100);
    wire BGE  = OP_BRA && (funct3 == 3'b101);
    wire BLTU = OP_BRA && (funct3 == 3'b110);
    wire BGEU = OP_BRA && (funct3 == 3'b111);

    // ---------------- U / J ----------------
    wire LUI   = OP_LUI;
    wire AUIPC = OP_AUIPC;
    wire JAL   = OP_JAL;
    wire JALR  = OP_JALR;

    // 指令归类（便于后续控制信号生成）
    wire is_load  = LB | LH | LW | LBU | LHU;
    wire is_store = SB | SH | SW;
    wire is_bra   = BEQ | BNE | BLT | BGE | BLTU | BGEU;
    wire is_rtype = ADD | SUB | SLL | SLT | SLTU | XOR | SRL | SRA | OR | AND;
    wire is_muldiv= MUL | MULH | MULHU | DIV | DIVU | REM | REMU;
    wire is_itype = ADDI | SLLI | SLTI | SLTIU | XORI | SRLI | SRAI | ORI | ANDI;

    // ---------------- npc_op ----------------
    wire NPC_OP_BRA  = is_bra;
    wire NPC_OP_JMP  = JAL;
    wire NPC_OP_JALR = JALR;
    wire NPC_OP_PC4  = !NPC_OP_BRA & !NPC_OP_JMP & !NPC_OP_JALR;

    // ---------------- rf_we ----------------
    wire RF_OP_WE = is_rtype | is_muldiv | is_itype | is_load | LUI | AUIPC | JAL | JALR;

    // ---------------- rf_wsel ----------------
    wire WB_OP_ALU = is_rtype | is_muldiv | is_itype | AUIPC;
    wire WB_OP_RAM = is_load;
    wire WB_OP_PC4 = JAL | JALR;
    wire WB_OP_EXT = LUI;

    // ---------------- sext_op ----------------
    wire EXT_OP_I = is_itype | is_load | JALR;
    wire EXT_OP_S = is_store;
    wire EXT_OP_B = is_bra;
    wire EXT_OP_U = LUI | AUIPC;
    wire EXT_OP_J = JAL;

    // ---------------- alu_op ----------------
    wire ALU_OP_ADD   = ADD | ADDI | is_load | is_store | AUIPC | JALR;
    wire ALU_OP_SUB   = SUB;
    wire ALU_OP_AND   = AND | ANDI;
    wire ALU_OP_OR    = OR  | ORI;
    wire ALU_OP_XOR   = XOR | XORI;
    wire ALU_OP_SLL   = SLL | SLLI;
    wire ALU_OP_SRL   = SRL | SRLI;
    wire ALU_OP_SRA   = SRA | SRAI;
    wire ALU_OP_SLT   = SLT | SLTI;
    wire ALU_OP_SLTU  = SLTU | SLTIU;
    wire ALU_OP_EQ    = BEQ;
    wire ALU_OP_NE    = BNE;
    wire ALU_OP_LT    = BLT;
    wire ALU_OP_GE    = BGE;
    wire ALU_OP_LTU   = BLTU;
    wire ALU_OP_GEU   = BGEU;
    wire ALU_OP_MUL   = MUL;
    wire ALU_OP_MULH  = MULH;
    wire ALU_OP_MULHU = MULHU;
    wire ALU_OP_DIV   = DIV;
    wire ALU_OP_DIVU  = DIVU;
    wire ALU_OP_REM   = REM;
    wire ALU_OP_REMU  = REMU;

    // ---------------- alua_sel ----------------
    wire ALU_A_SEL_PC  = AUIPC;                 // AUIPC 用 PC 作为 A
    wire ALU_A_SEL_RS1 = !AUIPC;

    // ---------------- alub_sel ----------------
    wire ALU_B_SEL_RS2 = is_rtype | is_muldiv | is_bra;
    wire ALU_B_SEL_EXT = is_itype | is_load | is_store | AUIPC | JALR;

    // ---------------- ram_r_op ----------------
    wire RAM_EXT_B  = LB;
    wire RAM_EXT_BU = LBU;
    wire RAM_EXT_H  = LH;
    wire RAM_EXT_HU = LHU;
    wire RAM_EXT_W  = LW;

    // ---------------- ram_w_op ----------------
    wire RAM_W_B  = SB;
    wire RAM_W_H  = SH;
    wire RAM_W_W  = SW;

    assign npc_op = {2{NPC_OP_PC4 }} & `NPC_PC4
                  | {2{NPC_OP_JALR}} & `NPC_JALR
                  | {2{NPC_OP_BRA }} & `NPC_BRA
                  | {2{NPC_OP_JMP }} & `NPC_JMP;

    assign rf_we = RF_OP_WE;

    assign rf_wsel = {2{WB_OP_ALU}} & `WB_ALU
                   | {2{WB_OP_RAM}} & `WB_RAM
                   | {2{WB_OP_PC4}} & `WB_PC4
                   | {2{WB_OP_EXT}} & `WB_EXT;

    assign sext_op = {3{EXT_OP_I}} & `EXT_I
                   | {3{EXT_OP_S}} & `EXT_S
                   | {3{EXT_OP_B}} & `EXT_B
                   | {3{EXT_OP_U}} & `EXT_U
                   | {3{EXT_OP_J}} & `EXT_J;

    assign alu_op = {5{ALU_OP_ADD  }} & `ALU_ADD
                  | {5{ALU_OP_SUB  }} & `ALU_SUB
                  | {5{ALU_OP_AND  }} & `ALU_AND
                  | {5{ALU_OP_OR   }} & `ALU_OR
                  | {5{ALU_OP_XOR  }} & `ALU_XOR
                  | {5{ALU_OP_SLL  }} & `ALU_SLL
                  | {5{ALU_OP_SRL  }} & `ALU_SRL
                  | {5{ALU_OP_SRA  }} & `ALU_SRA
                  | {5{ALU_OP_SLT  }} & `ALU_SLT
                  | {5{ALU_OP_SLTU }} & `ALU_SLTU
                  | {5{ALU_OP_EQ   }} & `ALU_EQ
                  | {5{ALU_OP_NE   }} & `ALU_NE
                  | {5{ALU_OP_LT   }} & `ALU_LT
                  | {5{ALU_OP_GE   }} & `ALU_GE
                  | {5{ALU_OP_LTU  }} & `ALU_LTU
                  | {5{ALU_OP_GEU  }} & `ALU_GEU
                  | {5{ALU_OP_MUL  }} & `ALU_MUL
                  | {5{ALU_OP_MULH }} & `ALU_MULH
                  | {5{ALU_OP_MULHU}} & `ALU_MULHU
                  | {5{ALU_OP_DIV  }} & `ALU_DIV
                  | {5{ALU_OP_DIVU }} & `ALU_DIVU
                  | {5{ALU_OP_REM  }} & `ALU_REM
                  | {5{ALU_OP_REMU }} & `ALU_REMU;

    assign alua_sel = ALU_A_SEL_PC & `ALU_A_PC | ALU_A_SEL_RS1 & `ALU_A_RS1;

    assign alub_sel = ALU_B_SEL_RS2 & `ALU_B_RS2 | ALU_B_SEL_EXT & `ALU_B_EXT;

    assign ram_r_op = {3{RAM_EXT_B }} & `RAM_EXT_B
                    | {3{RAM_EXT_BU}} & `RAM_EXT_BU
                    | {3{RAM_EXT_H }} & `RAM_EXT_H
                    | {3{RAM_EXT_HU}} & `RAM_EXT_HU
                    | {3{RAM_EXT_W }} & `RAM_EXT_W;

    assign ram_w_op = {4{RAM_W_B}} & `RAM_WE_B
                    | {4{RAM_W_H}} & `RAM_WE_H
                    | {4{RAM_W_W}} & `RAM_WE_W;

    assign is_mul = MUL | MULH | MULHU;
    assign is_div = DIV | DIVU | REM | REMU;

endmodule
