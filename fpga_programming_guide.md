# 奥卡姆FPGA编程完整指南

## 🚀 快速开始 (5分钟上手)

### 1. 硬件准备
```bash
# 推荐开发板 (选一个)
- Xilinx Arty A7-35T ($129) - 最佳选择
- DE10-Lite ($85) - 性价比高  
- iCEBreaker ($60) - 开源友好
```

### 2. 软件安装
```bash
# Xilinx Vivado (免费)
wget https://www.xilinx.com/support/download.html
# 或者开源工具链
sudo apt install yosys nextpnr-xilinx openocd
```

## 📝 编程方式

### 方式1: 汇编编程 (推荐)
```assembly
; 程序：计算 5! = 120
START:
    LOAD  num      ; acc = 5
    STORE result   ; result = 5
    SUB   one      ; acc = 4
    JZ    DONE     ; if acc==0 goto DONE
    
LOOP:
    STORE temp     ; temp = acc
    LOAD  result   ; acc = result
    ADD   result   ; acc = result * 2 (简化乘法)
    ADD   result   ; acc = result * 3
    ADD   result   ; acc = result * 4
    ADD   result   ; acc = result * 5
    STORE result   ; result = acc
    LOAD  temp     ; acc = temp
    SUB   one      ; acc = acc - 1
    JZ    DONE     ; if acc==0 goto DONE
    JMP   LOOP     ; goto LOOP
    
DONE:
    LOAD  result   ; acc = 120
    HALT           ; 停止

; 数据区
num:    .byte 5
one:    .byte 1  
result: .byte 0
temp:   .byte 0
```

### 方式2: 机器码直接编程
```verilog
// 在 occam_fpga_chip.v 中修改内存初始化
always @(posedge clk) begin
    if (reset) begin
        // 程序区 (地址0-15)
        memory[0] <= 8'b000_10000;  // LOAD 16  (num)
        memory[1] <= 8'b001_10010;  // STORE 18 (result) 
        memory[2] <= 8'b011_10001;  // SUB 17   (one)
        memory[3] <= 8'b101_01000;  // JZ 8     (DONE)
        memory[4] <= 8'b001_10011;  // STORE 19 (temp)
        memory[5] <= 8'b000_10010;  // LOAD 18  (result)
        memory[6] <= 8'b010_10010;  // ADD 18   (result*2)
        memory[7] <= 8'b111_00000;  // HALT
        
        // 数据区 (地址16-31)  
        memory[16] <= 8'd5;   // num
        memory[17] <= 8'd1;   // one
        memory[18] <= 8'd0;   // result
        memory[19] <= 8'd0;   // temp
    end
end
```

## 🔧 编译和上传流程

### Xilinx Vivado流程
```bash
# 1. 创建项目
vivado -mode batch -source create_project.tcl

# 2. 综合
vivado -mode batch -source synthesize.tcl

# 3. 实现  
vivado -mode batch -source implement.tcl

# 4. 生成比特流
vivado -mode batch -source generate_bitstream.tcl

# 5. 上传到FPGA
vivado -mode batch -source program_fpga.tcl
```

### 开源工具链流程
```bash
# 1. 综合
yosys -p "synth_xilinx -top occam_fpga_chip -edif occam.edif" occam_fpga_chip.v

# 2. 布局布线
nextpnr-xilinx --chipdb xc7a35tcsg324-1.bin --xdc arty.xdc --edif occam.edif --write occam.fasm

# 3. 生成比特流  
fasm2frames --part xc7a35tcsg324-1 occam.fasm > occam.frames
xc7frames2bit --part_file xc7a35tcsg324-1.yaml --frm_file occam.frames --output_file occam.bit

# 4. 上传
openocd -f arty.cfg -c "program occam.bit; exit"
```

## 📁 项目文件结构
```
fpga_project/
├── src/
│   ├── occam_fpga_chip.v      # 主CPU模块
│   ├── occam_assembler.py     # 汇编器
│   └── occam_programmer.py    # 编程工具
├── constraints/
│   ├── arty.xdc              # Arty开发板约束
│   └── timing.sdc            # 时序约束
├── scripts/
│   ├── build.tcl             # 构建脚本
│   └── program.tcl           # 编程脚本
└── examples/
    ├── factorial.asm         # 阶乘计算
    ├── fibonacci.asm         # 斐波那契
    └── sort.asm             # 排序算法
```
