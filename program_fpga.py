#!/usr/bin/env python3
"""
奥卡姆FPGA编程工具 - 一键编译上传
用法: python program_fpga.py program.asm [--board arty]
"""

import os
import sys
import subprocess
import argparse

# 支持的开发板配置
BOARDS = {
    'arty': {
        'part': 'xc7a35tcsg324-1',
        'xdc': 'arty.xdc',
        'programmer': 'vivado'
    },
    'de10lite': {
        'part': '10M50DAF484C7G', 
        'sdc': 'de10lite.sdc',
        'programmer': 'quartus'
    },
    'icebreaker': {
        'part': 'up5k',
        'pcf': 'icebreaker.pcf',
        'programmer': 'iceprog'
    }
}

def run_command(cmd, description):
    """执行命令并显示进度"""
    print(f"🔄 {description}...")
    result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    
    if result.returncode == 0:
        print(f"✅ {description} 完成")
        return True
    else:
        print(f"❌ {description} 失败:")
        print(result.stderr)
        return False

def program_xilinx(asm_file, board_config):
    """Xilinx FPGA编程流程"""
    base_name = asm_file.rsplit('.', 1)[0]
    
    # 1. 汇编
    if not run_command(f"python occam_assembler.py {asm_file}", "汇编"):
        return False
    
    # 2. 创建Vivado项目
    tcl_script = f"""
create_project occam_project ./build -part {board_config['part']} -force
add_files {{occam_fpga_chip.v}}
add_files -fileset constrs_1 {{{board_config['xdc']}}}
set_property top occam_fpga_chip [current_fileset]
"""
    
    with open('create_project.tcl', 'w') as f:
        f.write(tcl_script)
    
    if not run_command("vivado -mode batch -source create_project.tcl", "创建项目"):
        return False
    
    # 3. 综合和实现
    build_script = f"""
open_project ./build/occam_project.xpr
launch_runs synth_1 -jobs 4
wait_on_run synth_1
launch_runs impl_1 -jobs 4  
wait_on_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
"""
    
    with open('build.tcl', 'w') as f:
        f.write(build_script)
    
    if not run_command("vivado -mode batch -source build.tcl", "综合和实现"):
        return False
    
    # 4. 编程FPGA
    program_script = """
open_hw_manager
connect_hw_server
open_hw_target
set_property PROGRAM.FILE {./build/occam_project.runs/impl_1/occam_fpga_chip.bit} [get_hw_devices]
program_hw_devices [get_hw_devices]
close_hw_manager
"""
    
    with open('program.tcl', 'w') as f:
        f.write(program_script)
    
    return run_command("vivado -mode batch -source program.tcl", "编程FPGA")

def program_opensource(asm_file, board_config):
    """开源工具链编程流程"""
    base_name = asm_file.rsplit('.', 1)[0]
    
    # 1. 汇编
    if not run_command(f"python occam_assembler.py {asm_file}", "汇编"):
        return False
    
    # 2. 综合
    if not run_command(f"yosys -p 'synth_ice40 -top occam_fpga_chip -json {base_name}.json' occam_fpga_chip.v", "综合"):
        return False
    
    # 3. 布局布线
    if not run_command(f"nextpnr-ice40 --up5k --package sg48 --json {base_name}.json --pcf {board_config['pcf']} --asc {base_name}.asc", "布局布线"):
        return False
    
    # 4. 生成比特流
    if not run_command(f"icepack {base_name}.asc {base_name}.bin", "生成比特流"):
        return False
    
    # 5. 编程FPGA
    return run_command(f"iceprog {base_name}.bin", "编程FPGA")

def create_example_program():
    """创建示例程序"""
    example = """
; 奥卡姆FPGA示例程序：计算斐波那契数列
; F(0)=0, F(1)=1, F(n)=F(n-1)+F(n-2)

START:
    LOAD  zero     ; acc = 0 (F0)
    STORE fib_a    ; fib_a = 0
    LOAD  one      ; acc = 1 (F1) 
    STORE fib_b    ; fib_b = 1
    LOAD  count    ; acc = 5 (计算F5)
    
LOOP:
    SUB   one      ; acc = acc - 1
    JZ    DONE     ; if acc==0 goto DONE
    STORE temp     ; temp = acc
    
    LOAD  fib_a    ; acc = fib_a
    ADD   fib_b    ; acc = fib_a + fib_b
    STORE fib_c    ; fib_c = F(n)
    
    LOAD  fib_b    ; 更新fib_a = fib_b
    STORE fib_a
    LOAD  fib_c    ; 更新fib_b = fib_c  
    STORE fib_b
    
    LOAD  temp     ; 恢复计数器
    JMP   LOOP     ; 继续循环
    
DONE:
    LOAD  fib_b    ; 结果在fib_b中
    HALT           ; 停止

; 数据区
zero:   .byte 0
one:    .byte 1
count:  .byte 5
fib_a:  .byte 0
fib_b:  .byte 0  
fib_c:  .byte 0
temp:   .byte 0
"""
    
    with open('fibonacci.asm', 'w') as f:
        f.write(example)
    
    print("✅ 创建示例程序: fibonacci.asm")

def main():
    parser = argparse.ArgumentParser(description='奥卡姆FPGA编程工具')
    parser.add_argument('asm_file', nargs='?', help='汇编文件')
    parser.add_argument('--board', default='arty', choices=BOARDS.keys(), help='目标开发板')
    parser.add_argument('--example', action='store_true', help='创建示例程序')
    parser.add_argument('--toolchain', choices=['vivado', 'opensource'], default='vivado', help='工具链选择')
    
    args = parser.parse_args()
    
    if args.example:
        create_example_program()
        return
    
    if not args.asm_file:
        print("错误: 请指定汇编文件或使用 --example 创建示例")
        return
    
    if not os.path.exists(args.asm_file):
        print(f"错误: 找不到文件 {args.asm_file}")
        return
    
    board_config = BOARDS[args.board]
    
    print(f"🚀 开始编程 {args.board} 开发板")
    print(f"📁 汇编文件: {args.asm_file}")
    print(f"🔧 工具链: {args.toolchain}")
    
    if args.toolchain == 'vivado':
        success = program_xilinx(args.asm_file, board_config)
    else:
        success = program_opensource(args.asm_file, board_config)
    
    if success:
        print("🎉 编程完成！FPGA已准备就绪")
    else:
        print("💥 编程失败，请检查错误信息")

if __name__ == "__main__":
    main()
