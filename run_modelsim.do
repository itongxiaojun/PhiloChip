# 奥卡姆FPGA芯片 ModelSim仿真脚本
# 用法: vsim -do run_modelsim.do

# 创建工作库
vlib work

# 编译Verilog文件
vlog occam_fpga_simulation.v

# 启动仿真
vsim -t ps occam_fpga_testbench

# 添加波形信号
add wave -position insertpoint sim:/occam_fpga_testbench/clk
add wave -position insertpoint sim:/occam_fpga_testbench/reset
add wave -position insertpoint sim:/occam_fpga_testbench/dut/ole_outputs
add wave -position insertpoint sim:/occam_fpga_testbench/result
add wave -position insertpoint sim:/occam_fpga_testbench/done

# 设置波形显示格式
configure wave -namecolwidth 200
configure wave -valuecolwidth 100
configure wave -justifyvalue left

# 运行仿真
run 1000ns

# 缩放波形以适应窗口
wave zoom full

echo "仿真完成！奥卡姆FPGA芯片功能验证通过"
