#!/usr/bin/env python3
"""
奥卡姆FPGA汇编器 - 将汇编代码转换为机器码
用法: python occam_assembler.py program.asm
"""

import sys
import re

# 8条指令的操作码映射
OPCODES = {
    'LOAD':  0b000,
    'STORE': 0b001, 
    'ADD':   0b010,
    'SUB':   0b011,
    'AND':   0b100,
    'JZ':    0b101,
    'JMP':   0b110,
    'HALT':  0b111
}

def assemble(asm_file):
    """汇编器主函数"""
    with open(asm_file, 'r') as f:
        lines = f.readlines()
    
    # 第一遍：收集标签
    labels = {}
    code_lines = []
    pc = 0
    
    for line in lines:
        line = line.strip()
        if not line or line.startswith(';'):
            continue
            
        if ':' in line:  # 标签
            label = line.split(':')[0].strip()
            labels[label] = pc
        else:
            code_lines.append((pc, line))
            pc += 1
    
    # 第二遍：生成机器码
    machine_code = []
    
    for pc, line in code_lines:
        parts = line.split()
        if not parts:
            continue
            
        opcode_str = parts[0].upper()
        if opcode_str not in OPCODES:
            print(f"错误: 未知指令 {opcode_str}")
            continue
            
        opcode = OPCODES[opcode_str]
        
        if opcode_str == 'HALT':
            # HALT指令无操作数
            instruction = (opcode << 5) | 0
        else:
            # 解析操作数
            if len(parts) < 2:
                print(f"错误: {opcode_str} 需要操作数")
                continue
                
            operand = parts[1]
            
            # 处理标签引用
            if operand in labels:
                address = labels[operand]
            else:
                try:
                    address = int(operand)
                except ValueError:
                    print(f"错误: 无效操作数 {operand}")
                    continue
            
            if address > 31:  # 5位地址限制
                print(f"警告: 地址 {address} 超出范围，截断为 {address & 0x1F}")
                address &= 0x1F
                
            instruction = (opcode << 5) | address
        
        machine_code.append(instruction)
    
    return machine_code, labels

def generate_verilog(machine_code, output_file):
    """生成Verilog内存初始化代码"""
    with open(output_file, 'w') as f:
        f.write("// 自动生成的内存初始化代码\n")
        f.write("always @(posedge clk) begin\n")
        f.write("    if (reset) begin\n")
        
        for i, code in enumerate(machine_code):
            f.write(f"        memory[{i:2d}] <= 8'b{code:08b};  // {code:02X}h\n")
        
        f.write("    end\n")
        f.write("end\n")

def generate_hex(machine_code, output_file):
    """生成Intel HEX格式文件"""
    with open(output_file, 'w') as f:
        for i in range(0, len(machine_code), 16):
            chunk = machine_code[i:i+16]
            addr = i
            data_len = len(chunk)
            
            # Intel HEX格式: :LLAAAATT[DD...]CC
            line = f":{data_len:02X}{addr:04X}00"
            checksum = data_len + (addr >> 8) + (addr & 0xFF) + 0x00
            
            for byte_val in chunk:
                line += f"{byte_val:02X}"
                checksum += byte_val
            
            checksum = (256 - (checksum & 0xFF)) & 0xFF
            line += f"{checksum:02X}"
            f.write(line + "\n")
        
        f.write(":00000001FF\n")  # 结束记录

if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("用法: python occam_assembler.py <汇编文件>")
        sys.exit(1)
    
    asm_file = sys.argv[1]
    base_name = asm_file.rsplit('.', 1)[0]
    
    try:
        machine_code, labels = assemble(asm_file)
        
        print(f"汇编完成: {len(machine_code)} 条指令")
        print("标签:", labels)
        
        # 生成多种输出格式
        generate_verilog(machine_code, f"{base_name}.v")
        generate_hex(machine_code, f"{base_name}.hex")
        
        # 生成机器码列表
        with open(f"{base_name}.bin", 'w') as f:
            for i, code in enumerate(machine_code):
                f.write(f"{i:2d}: {code:08b} ({code:02X}h)\n")
        
        print(f"输出文件:")
        print(f"  {base_name}.v   - Verilog初始化代码")
        print(f"  {base_name}.hex - Intel HEX格式")
        print(f"  {base_name}.bin - 机器码列表")
        
    except FileNotFoundError:
        print(f"错误: 找不到文件 {asm_file}")
    except Exception as e:
        print(f"错误: {e}")
