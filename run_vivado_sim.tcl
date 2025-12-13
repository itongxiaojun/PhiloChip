# 奥卡姆FPGA芯片 Vivado仿真脚本
# 用法: vivado -mode batch -source run_vivado_sim.tcl

# 创建仿真项目
create_project occam_fpga_sim ./sim_project -part xc7a35tcsg324-1 -force

# 添加源文件
add_files -fileset sources_1 occam_fpga_simulation.v
set_property top occam_fpga_testbench [get_filesets sim_1]

# 仿真设置
set_property -name {xsim.simulate.runtime} -value {1000ns} -objects [get_filesets sim_1]
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

# 启动仿真
launch_simulation

# 添加波形
add_wave {{/occam_fpga_testbench/dut/clk}}
add_wave {{/occam_fpga_testbench/dut/reset}}
add_wave {{/occam_fpga_testbench/dut/ole_outputs}}
add_wave {{/occam_fpga_testbench/dut/result}}

# 运行仿真
run 1000ns

# 保存波形
save_wave_config occam_fpga_waves.wcfg

puts "仿真完成！查看波形文件: occam_fpga_waves.wcfg"
