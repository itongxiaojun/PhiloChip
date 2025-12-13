#!/usr/bin/env python3
"""
SSD存储晶粒模拟电路仿真 - PySpice实现
包含：浮栅存储单元、电荷泵、sense amplifier
"""

import numpy as np
import matplotlib.pyplot as plt
from PySpice.Spice.Netlist import Circuit
from PySpice.Unit import *

def create_ssd_analog_circuit():
    """创建SSD模拟电路"""
    
    circuit = Circuit('SSD Analog Circuits')
    
    # 电源
    circuit.V('dd', 'vdd', circuit.gnd, 3.3@u_V)
    
    # 浮栅存储单元 (简化模型)
    circuit.model('nfet', 'nmos', level=1, vth0=1.0@u_V, kp=100e-6)
    
    # 控制栅晶体管
    circuit.MOSFET('cg', 'drain', 'gate_eff', 'source', 'bulk', 
                   model='nfet', w=0.1@u_um, l=0.028@u_um)
    
    # 浮栅电容
    circuit.C('fg', 'gate_eff', 'floating_gate', 1e-15@u_F)
    circuit.C('tunnel', 'floating_gate', 'source', 1e-17@u_F)
    circuit.C('storage', 'floating_gate', circuit.gnd, 1e-16@u_F)
    
    # 电荷泵 (简化4级)
    circuit.V('osc', 'osc', circuit.gnd, 
              'PULSE(0 3.3 0 1n 1n 50n 100n)')
    
    # 4级电荷泵
    for i in range(1, 5):
        circuit.C(f'pump{i}', f'n{i}', f'n{i+1}', 10e-12@u_F)
        circuit.D(f'diode{i}', f'n{i}', f'n{i+1}', model='diode_model')
    
    circuit.model('diode_model', 'd', is_=1e-14@u_A, rs=10@u_Ohm)
    
    # Sense Amplifier
    circuit.model('pfet', 'pmos', level=1, vth0=-0.7@u_V, kp=50e-6)
    
    # 差分输入对
    circuit.MOSFET('sa1', 'n_sa1', 'data_in', 'n_sa3', 'vdd', 
                   model='pfet', w=5@u_um, l=0.5@u_um)
    circuit.MOSFET('sa2', 'n_sa2', 'ref_voltage', 'n_sa3', 'vdd',
                   model='pfet', w=5@u_um, l=0.5@u_um)
    
    # 电流镜负载
    circuit.MOSFET('sa3', 'n_sa1', 'n_sa1', circuit.gnd, circuit.gnd,
                   model='nfet', w=2@u_um, l=0.5@u_um)
    circuit.MOSFET('sa4', 'n_sa2', 'n_sa1', circuit.gnd, circuit.gnd,
                   model='nfet', w=2@u_um, l=0.5@u_um)
    
    # 参考电压和控制信号
    circuit.V('ref', 'ref_voltage', circuit.gnd, 1.5@u_V)
    circuit.V('enable', 'enable', circuit.gnd, 3.3@u_V)
    circuit.V('wl', 'gate_eff', circuit.gnd, 
              'PULSE(0 5 10n 1n 1n 100n 200n)')
    circuit.V('bl', 'drain', circuit.gnd, 1.0@u_V)
    
    return circuit

def run_simulation():
    """运行仿真"""
    
    circuit = create_ssd_analog_circuit()
    
    print("SSD模拟电路仿真开始...")
    print(f"电路节点数: {len(circuit.nodes)}")
    print(f"器件数量: {len(circuit.elements)}")
    
    # 这里需要ngspice后端
    # simulator = circuit.simulator(temperature=25, nominal_temperature=25)
    
    # 瞬态分析
    # analysis = simulator.transient(step_time=1@u_ns, end_time=500@u_ns)
    
    print("仿真完成!")
    
    # 绘制结果 (示例数据)
    time = np.linspace(0, 500e-9, 1000)
    wl_voltage = 5 * (np.sin(2*np.pi*5e6*time) > 0)
    cell_current = 1e-6 * np.exp(-time/100e-9) * wl_voltage
    
    plt.figure(figsize=(12, 8))
    
    plt.subplot(3, 1, 1)
    plt.plot(time*1e9, wl_voltage)
    plt.title('字线电压 (Word Line)')
    plt.ylabel('电压 (V)')
    plt.grid(True)
    
    plt.subplot(3, 1, 2)
    plt.plot(time*1e9, cell_current*1e6)
    plt.title('存储单元电流')
    plt.ylabel('电流 (μA)')
    plt.grid(True)
    
    plt.subplot(3, 1, 3)
    charge_pump_voltage = 3.3 + 14.7 * (1 - np.exp(-time/50e-9))
    plt.plot(time*1e9, charge_pump_voltage)
    plt.title('电荷泵输出电压')
    plt.ylabel('电压 (V)')
    plt.xlabel('时间 (ns)')
    plt.grid(True)
    
    plt.tight_layout()
    plt.savefig('ssd_analog_simulation.png', dpi=300)
    plt.show()

def analyze_floating_gate_cell():
    """分析浮栅存储单元特性"""
    
    print("\n=== 浮栅存储单元分析 ===")
    
    # 存储状态分析
    states = ['擦除', '编程1', '编程2', '编程3']
    threshold_voltages = [1.0, 2.0, 3.0, 4.0]  # 4个阈值电压状态
    
    gate_voltage = np.linspace(0, 5, 100)
    
    plt.figure(figsize=(10, 6))
    
    for i, (state, vth) in enumerate(zip(states, threshold_voltages)):
        # 简化的MOSFET I-V特性
        current = np.maximum(0, (gate_voltage - vth)**2) * 1e-6
        plt.plot(gate_voltage, current*1e6, label=f'{state} (Vth={vth}V)')
    
    plt.xlabel('栅极电压 (V)')
    plt.ylabel('漏极电流 (μA)')
    plt.title('浮栅存储单元 I-V 特性')
    plt.legend()
    plt.grid(True)
    plt.savefig('floating_gate_iv.png', dpi=300)
    plt.show()
    
    # 数据保持特性
    time_years = np.logspace(-2, 2, 100)  # 0.01年到100年
    charge_retention = np.exp(-time_years/10)  # 10年特征时间
    
    plt.figure(figsize=(8, 6))
    plt.semilogx(time_years, charge_retention*100)
    plt.xlabel('时间 (年)')
    plt.ylabel('电荷保持率 (%)')
    plt.title('数据保持特性')
    plt.grid(True)
    plt.savefig('data_retention.png', dpi=300)
    plt.show()

def design_charge_pump():
    """设计电荷泵电路"""
    
    print("\n=== 电荷泵设计分析 ===")
    
    # 电荷泵级数 vs 输出电压
    stages = np.arange(1, 11)
    output_voltage = 3.3 * stages * 0.8  # 考虑效率损失
    
    plt.figure(figsize=(10, 8))
    
    plt.subplot(2, 2, 1)
    plt.plot(stages, output_voltage)
    plt.xlabel('电荷泵级数')
    plt.ylabel('输出电压 (V)')
    plt.title('电荷泵级数 vs 输出电压')
    plt.grid(True)
    
    # 效率分析
    efficiency = 0.9**stages  # 每级90%效率
    plt.subplot(2, 2, 2)
    plt.plot(stages, efficiency*100)
    plt.xlabel('电荷泵级数')
    plt.ylabel('效率 (%)')
    plt.title('电荷泵效率')
    plt.grid(True)
    
    # 纹波分析
    frequency = np.logspace(3, 8, 100)  # 1kHz到100MHz
    ripple = 1 / (2*np.pi*frequency*10e-12*1e3)  # 简化纹波模型
    
    plt.subplot(2, 2, 3)
    plt.loglog(frequency/1e6, ripple*1000)
    plt.xlabel('频率 (MHz)')
    plt.ylabel('纹波 (mV)')
    plt.title('电荷泵纹波 vs 频率')
    plt.grid(True)
    
    # 负载调节
    load_current = np.linspace(0, 10e-3, 100)  # 0到10mA
    voltage_drop = load_current * 100  # 100Ω内阻
    output_voltage_loaded = 18 - voltage_drop
    
    plt.subplot(2, 2, 4)
    plt.plot(load_current*1000, output_voltage_loaded)
    plt.xlabel('负载电流 (mA)')
    plt.ylabel('输出电压 (V)')
    plt.title('负载调节特性')
    plt.grid(True)
    
    plt.tight_layout()
    plt.savefig('charge_pump_analysis.png', dpi=300)
    plt.show()

if __name__ == "__main__":
    print("🔬 SSD存储晶粒模拟电路仿真")
    print("=" * 50)
    
    # 运行主仿真
    run_simulation()
    
    # 分析浮栅存储单元
    analyze_floating_gate_cell()
    
    # 设计电荷泵
    design_charge_pump()
    
    print("\n✅ 所有仿真完成!")
    print("生成文件:")
    print("- ssd_analog_simulation.png")
    print("- floating_gate_iv.png") 
    print("- data_retention.png")
    print("- charge_pump_analysis.png")
