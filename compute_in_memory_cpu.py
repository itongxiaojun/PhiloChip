#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
存算一体CPU (Compute-in-Memory CPU) - 32指令
设计理念：存储即计算，计算即存储
核心思想：消除存储与计算的边界，数据在哪里，计算就在哪里

作者：PhiloChip项目组
日期：2025-12-12
"""

class ComputeInMemoryCPU:
    """存算一体CPU架构"""
    
    def __init__(self):
        # 存算一体存储阵列 (每个单元既存储又计算)
        self.memory_array = {}  # 地址 -> (数据, 计算能力)
        self.pc = 0
        self.status = {'zero': False, 'carry': False, 'overflow': False}
        
        # 指令集定义
        self.instructions = {
            # === 1. 存储原生计算 (8指令) ===
            'STORE_ADD': self.store_add,        # 存储时直接加法
            'STORE_SUB': self.store_sub,        # 存储时直接减法
            'STORE_MUL': self.store_mul,        # 存储时直接乘法
            'STORE_AND': self.store_and,        # 存储时直接与运算
            'STORE_OR': self.store_or,          # 存储时直接或运算
            'STORE_XOR': self.store_xor,        # 存储时直接异或
            'STORE_CMP': self.store_cmp,        # 存储时直接比较
            'STORE_SET': self.store_set,        # 条件存储
            
            # === 2. 阵列并行计算 (8指令) ===
            'ARRAY_ADD': self.array_add,        # 整个阵列并行加法
            'ARRAY_SUB': self.array_sub,        # 整个阵列并行减法
            'ARRAY_MUL': self.array_mul,        # 整个阵列并行乘法
            'ARRAY_DOT': self.array_dot,        # 点积运算(AI核心)
            'ARRAY_CONV': self.array_conv,      # 卷积运算(CNN核心)
            'ARRAY_MAX': self.array_max,        # 并行求最大值
            'ARRAY_MIN': self.array_min,        # 并行求最小值
            'ARRAY_SUM': self.array_sum,        # 并行求和
            
            # === 3. 就地变换 (8指令) ===
            'INPLACE_INC': self.inplace_inc,    # 就地自增
            'INPLACE_DEC': self.inplace_dec,    # 就地自减
            'INPLACE_NEG': self.inplace_neg,    # 就地取反
            'INPLACE_ABS': self.inplace_abs,    # 就地绝对值
            'INPLACE_SHL': self.inplace_shl,    # 就地左移
            'INPLACE_SHR': self.inplace_shr,    # 就地右移
            'INPLACE_ROT': self.inplace_rot,    # 就地循环移位
            'INPLACE_SWAP': self.inplace_swap,  # 就地交换
            
            # === 4. 控制与同步 (8指令) ===
            'SYNC_ARRAY': self.sync_array,      # 阵列同步
            'BARRIER': self.barrier,            # 同步屏障
            'BROADCAST': self.broadcast,        # 广播数据
            'REDUCE': self.reduce,              # 归约操作
            'SCATTER': self.scatter,            # 分散数据
            'GATHER': self.gather,              # 收集数据
            'PIPELINE': self.pipeline,          # 流水线控制
            'HALT': self.halt                   # 停机
        }
        
        print("🧠 存算一体CPU初始化完成")
        print("💡 核心理念：存储即计算，计算即存储")
        print(f"📊 指令集：{len(self.instructions)}条指令")
    
    # === 1. 存储原生计算 ===
    def store_add(self, addr, value):
        """存储时直接加法：新值 = 原值 + 输入值"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        new_value = old_value + value
        self.memory_array[addr] = (new_value, True)
        self._update_flags(new_value)
        return f"STORE_ADD: [{addr}] = {old_value} + {value} = {new_value}"
    
    def store_sub(self, addr, value):
        """存储时直接减法"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        new_value = old_value - value
        self.memory_array[addr] = (new_value, True)
        self._update_flags(new_value)
        return f"STORE_SUB: [{addr}] = {old_value} - {value} = {new_value}"
    
    def store_mul(self, addr, value):
        """存储时直接乘法"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        new_value = old_value * value
        self.memory_array[addr] = (new_value, True)
        return f"STORE_MUL: [{addr}] = {old_value} * {value} = {new_value}"
    
    def store_and(self, addr, value):
        """存储时直接与运算"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        new_value = old_value & value
        self.memory_array[addr] = (new_value, True)
        return f"STORE_AND: [{addr}] = {old_value} & {value} = {new_value}"
    
    def store_or(self, addr, value):
        """存储时直接或运算"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        new_value = old_value | value
        self.memory_array[addr] = (new_value, True)
        return f"STORE_OR: [{addr}] = {old_value} | {value} = {new_value}"
    
    def store_xor(self, addr, value):
        """存储时直接异或"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        new_value = old_value ^ value
        self.memory_array[addr] = (new_value, True)
        return f"STORE_XOR: [{addr}] = {old_value} ^ {value} = {new_value}"
    
    def store_cmp(self, addr, value):
        """存储时直接比较"""
        old_value = self.memory_array.get(addr, (0, True))[0]
        result = 1 if old_value > value else (-1 if old_value < value else 0)
        self.memory_array[addr] = (result, True)
        return f"STORE_CMP: [{addr}] = cmp({old_value}, {value}) = {result}"
    
    def store_set(self, addr, value, condition):
        """条件存储"""
        if self._check_condition(condition):
            self.memory_array[addr] = (value, True)
            return f"STORE_SET: [{addr}] = {value} (条件满足)"
        return f"STORE_SET: [{addr}] 未改变 (条件不满足)"
    
    # === 2. 阵列并行计算 ===
    def array_add(self, start_addr, end_addr, value):
        """整个阵列并行加法"""
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                old_val = self.memory_array[addr][0]
                self.memory_array[addr] = (old_val + value, True)
                count += 1
        return f"ARRAY_ADD: {count}个单元并行加{value}"
    
    def array_sub(self, start_addr, end_addr, value):
        """整个阵列并行减法"""
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                old_val = self.memory_array[addr][0]
                self.memory_array[addr] = (old_val - value, True)
                count += 1
        return f"ARRAY_SUB: {count}个单元并行减{value}"
    
    def array_mul(self, start_addr, end_addr, value):
        """整个阵列并行乘法"""
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                old_val = self.memory_array[addr][0]
                self.memory_array[addr] = (old_val * value, True)
                count += 1
        return f"ARRAY_MUL: {count}个单元并行乘{value}"
    
    def array_dot(self, addr1_start, addr1_end, addr2_start):
        """点积运算 - AI神经网络核心"""
        result = 0
        count = 0
        for i, addr1 in enumerate(range(addr1_start, addr1_end + 1)):
            addr2 = addr2_start + i
            if addr1 in self.memory_array and addr2 in self.memory_array:
                val1 = self.memory_array[addr1][0]
                val2 = self.memory_array[addr2][0]
                result += val1 * val2
                count += 1
        return f"ARRAY_DOT: {count}对元素点积 = {result}"
    
    def array_conv(self, input_start, kernel_start, output_addr, kernel_size):
        """卷积运算 - CNN核心"""
        result = 0
        for i in range(kernel_size):
            input_addr = input_start + i
            kernel_addr = kernel_start + i
            if input_addr in self.memory_array and kernel_addr in self.memory_array:
                input_val = self.memory_array[input_addr][0]
                kernel_val = self.memory_array[kernel_addr][0]
                result += input_val * kernel_val
        self.memory_array[output_addr] = (result, True)
        return f"ARRAY_CONV: 卷积结果 = {result}"
    
    def array_max(self, start_addr, end_addr):
        """并行求最大值"""
        max_val = float('-inf')
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                val = self.memory_array[addr][0]
                max_val = max(max_val, val)
                count += 1
        return f"ARRAY_MAX: {count}个元素最大值 = {max_val}"
    
    def array_min(self, start_addr, end_addr):
        """并行求最小值"""
        min_val = float('inf')
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                val = self.memory_array[addr][0]
                min_val = min(min_val, val)
                count += 1
        return f"ARRAY_MIN: {count}个元素最小值 = {min_val}"
    
    def array_sum(self, start_addr, end_addr):
        """并行求和"""
        total = 0
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                val = self.memory_array[addr][0]
                total += val
                count += 1
        return f"ARRAY_SUM: {count}个元素求和 = {total}"
    
    # === 3. 就地变换 ===
    def inplace_inc(self, addr):
        """就地自增"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            self.memory_array[addr] = (old_val + 1, True)
            return f"INPLACE_INC: [{addr}] {old_val} -> {old_val + 1}"
        return f"INPLACE_INC: [{addr}] 不存在"
    
    def inplace_dec(self, addr):
        """就地自减"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            self.memory_array[addr] = (old_val - 1, True)
            return f"INPLACE_DEC: [{addr}] {old_val} -> {old_val - 1}"
        return f"INPLACE_DEC: [{addr}] 不存在"
    
    def inplace_neg(self, addr):
        """就地取反"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            self.memory_array[addr] = (-old_val, True)
            return f"INPLACE_NEG: [{addr}] {old_val} -> {-old_val}"
        return f"INPLACE_NEG: [{addr}] 不存在"
    
    def inplace_abs(self, addr):
        """就地绝对值"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            new_val = abs(old_val)
            self.memory_array[addr] = (new_val, True)
            return f"INPLACE_ABS: [{addr}] {old_val} -> {new_val}"
        return f"INPLACE_ABS: [{addr}] 不存在"
    
    def inplace_shl(self, addr, bits):
        """就地左移"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            new_val = old_val << bits
            self.memory_array[addr] = (new_val, True)
            return f"INPLACE_SHL: [{addr}] {old_val} << {bits} = {new_val}"
        return f"INPLACE_SHL: [{addr}] 不存在"
    
    def inplace_shr(self, addr, bits):
        """就地右移"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            new_val = old_val >> bits
            self.memory_array[addr] = (new_val, True)
            return f"INPLACE_SHR: [{addr}] {old_val} >> {bits} = {new_val}"
        return f"INPLACE_SHR: [{addr}] 不存在"
    
    def inplace_rot(self, addr, bits):
        """就地循环移位"""
        if addr in self.memory_array:
            old_val = self.memory_array[addr][0]
            # 简化的8位循环移位
            new_val = ((old_val << bits) | (old_val >> (8 - bits))) & 0xFF
            self.memory_array[addr] = (new_val, True)
            return f"INPLACE_ROT: [{addr}] {old_val} rot {bits} = {new_val}"
        return f"INPLACE_ROT: [{addr}] 不存在"
    
    def inplace_swap(self, addr1, addr2):
        """就地交换"""
        if addr1 in self.memory_array and addr2 in self.memory_array:
            val1 = self.memory_array[addr1][0]
            val2 = self.memory_array[addr2][0]
            self.memory_array[addr1] = (val2, True)
            self.memory_array[addr2] = (val1, True)
            return f"INPLACE_SWAP: [{addr1}]={val2}, [{addr2}]={val1}"
        return f"INPLACE_SWAP: 地址不存在"
    
    # === 4. 控制与同步 ===
    def sync_array(self, start_addr, end_addr):
        """阵列同步"""
        count = 0
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                count += 1
        return f"SYNC_ARRAY: {count}个单元同步完成"
    
    def barrier(self):
        """同步屏障"""
        return "BARRIER: 所有计算单元同步"
    
    def broadcast(self, source_addr, start_addr, end_addr):
        """广播数据"""
        if source_addr in self.memory_array:
            source_val = self.memory_array[source_addr][0]
            count = 0
            for addr in range(start_addr, end_addr + 1):
                self.memory_array[addr] = (source_val, True)
                count += 1
            return f"BROADCAST: 值{source_val}广播到{count}个单元"
        return "BROADCAST: 源地址不存在"
    
    def reduce(self, start_addr, end_addr, operation):
        """归约操作"""
        values = []
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                values.append(self.memory_array[addr][0])
        
        if not values:
            return "REDUCE: 无数据"
        
        if operation == 'sum':
            result = sum(values)
        elif operation == 'max':
            result = max(values)
        elif operation == 'min':
            result = min(values)
        else:
            result = values[0]
        
        return f"REDUCE: {operation}({len(values)}个值) = {result}"
    
    def scatter(self, source_addr, start_addr, count):
        """分散数据"""
        if source_addr in self.memory_array:
            source_val = self.memory_array[source_addr][0]
            for i in range(count):
                addr = start_addr + i
                self.memory_array[addr] = (source_val + i, True)
            return f"SCATTER: 从[{source_addr}]分散到{count}个单元"
        return "SCATTER: 源地址不存在"
    
    def gather(self, start_addr, end_addr, dest_addr):
        """收集数据"""
        values = []
        for addr in range(start_addr, end_addr + 1):
            if addr in self.memory_array:
                values.append(self.memory_array[addr][0])
        
        # 简化：存储第一个值
        if values:
            self.memory_array[dest_addr] = (values[0], True)
            return f"GATHER: 收集{len(values)}个值到[{dest_addr}]"
        return "GATHER: 无数据收集"
    
    def pipeline(self, stage):
        """流水线控制"""
        return f"PIPELINE: 流水线阶段{stage}执行"
    
    def halt(self):
        """停机"""
        return "HALT: 存算一体CPU停机"
    
    # === 辅助方法 ===
    def _update_flags(self, value):
        """更新状态标志"""
        self.status['zero'] = (value == 0)
        self.status['carry'] = (value > 0xFFFFFFFF)
        self.status['overflow'] = (value > 2147483647 or value < -2147483648)
    
    def _check_condition(self, condition):
        """检查条件"""
        if condition == 'zero':
            return self.status['zero']
        elif condition == 'carry':
            return self.status['carry']
        elif condition == 'overflow':
            return self.status['overflow']
        return True
    
    def execute(self, instruction, *args):
        """执行指令"""
        if instruction in self.instructions:
            return self.instructions[instruction](*args)
        else:
            return f"未知指令: {instruction}"
    
    def show_memory(self):
        """显示存储阵列状态"""
        print("\n📊 存算一体存储阵列状态:")
        if not self.memory_array:
            print("  (空)")
            return
        
        for addr in sorted(self.memory_array.keys()):
            value, can_compute = self.memory_array[addr]
            compute_status = "✓" if can_compute else "✗"
            print(f"  [{addr:3d}]: {value:8} (计算能力: {compute_status})")
    
    def show_instructions(self):
        """显示指令集"""
        print("\n🧠 存算一体CPU指令集 (32条):")
        
        categories = [
            ("存储原生计算", ["STORE_ADD", "STORE_SUB", "STORE_MUL", "STORE_AND", 
                           "STORE_OR", "STORE_XOR", "STORE_CMP", "STORE_SET"]),
            ("阵列并行计算", ["ARRAY_ADD", "ARRAY_SUB", "ARRAY_MUL", "ARRAY_DOT",
                           "ARRAY_CONV", "ARRAY_MAX", "ARRAY_MIN", "ARRAY_SUM"]),
            ("就地变换", ["INPLACE_INC", "INPLACE_DEC", "INPLACE_NEG", "INPLACE_ABS",
                        "INPLACE_SHL", "INPLACE_SHR", "INPLACE_ROT", "INPLACE_SWAP"]),
            ("控制与同步", ["SYNC_ARRAY", "BARRIER", "BROADCAST", "REDUCE",
                          "SCATTER", "GATHER", "PIPELINE", "HALT"])
        ]
        
        for category, instructions in categories:
            print(f"\n  {category} ({len(instructions)}条):")
            for i, inst in enumerate(instructions, 1):
                print(f"    {i:2d}. {inst}")


def demonstrate_compute_in_memory():
    """演示存算一体CPU"""
    print("=" * 60)
    print("🧠 存算一体CPU演示")
    print("💡 核心理念：存储即计算，计算即存储")
    print("=" * 60)
    
    cpu = ComputeInMemoryCPU()
    cpu.show_instructions()
    
    print("\n" + "=" * 60)
    print("🚀 实际演示")
    print("=" * 60)
    
    # 1. 存储原生计算演示
    print("\n1️⃣ 存储原生计算演示:")
    print(cpu.execute('STORE_ADD', 100, 10))    # [100] = 0 + 10 = 10
    print(cpu.execute('STORE_ADD', 100, 5))     # [100] = 10 + 5 = 15
    print(cpu.execute('STORE_MUL', 100, 2))     # [100] = 15 * 2 = 30
    
    # 2. 初始化数组数据
    print("\n2️⃣ 初始化数组数据:")
    for i in range(10):
        cpu.memory_array[i] = (i + 1, True)  # [0]=1, [1]=2, ..., [9]=10
    print("初始化数组: [0]=1, [1]=2, ..., [9]=10")
    
    # 3. 阵列并行计算演示
    print("\n3️⃣ 阵列并行计算演示:")
    print(cpu.execute('ARRAY_ADD', 0, 9, 10))   # 所有元素+10
    print(cpu.execute('ARRAY_MUL', 0, 4, 2))    # 前5个元素*2
    print(cpu.execute('ARRAY_SUM', 0, 9))       # 求和
    print(cpu.execute('ARRAY_MAX', 0, 9))       # 最大值
    
    # 4. AI计算演示 - 点积
    print("\n4️⃣ AI计算演示 - 神经网络点积:")
    # 准备权重和输入
    for i in range(5):
        cpu.memory_array[20 + i] = (0.5, True)  # 权重
        cpu.memory_array[30 + i] = (i + 1, True)  # 输入
    print(cpu.execute('ARRAY_DOT', 20, 24, 30))  # 点积运算
    
    # 5. 就地变换演示
    print("\n5️⃣ 就地变换演示:")
    cpu.memory_array[50] = (8, True)
    print(cpu.execute('INPLACE_INC', 50))       # 自增
    print(cpu.execute('INPLACE_SHL', 50, 2))    # 左移2位
    print(cpu.execute('INPLACE_NEG', 50))       # 取反
    print(cpu.execute('INPLACE_ABS', 50))       # 绝对值
    
    # 6. 控制与同步演示
    print("\n6️⃣ 控制与同步演示:")
    print(cpu.execute('BROADCAST', 100, 60, 65))  # 广播
    print(cpu.execute('REDUCE', 60, 65, 'sum'))   # 归约求和
    print(cpu.execute('SYNC_ARRAY', 0, 100))      # 同步
    print(cpu.execute('BARRIER'))                 # 屏障
    
    cpu.show_memory()
    
    print("\n" + "=" * 60)
    print("🎯 存算一体CPU核心优势")
    print("=" * 60)
    print("✅ 零数据传输延迟 - 数据在哪里，计算就在哪里")
    print("✅ 超高并行度 - 整个存储阵列同时计算")
    print("✅ 极低功耗 - 消除60-80%的数据传输功耗")
    print("✅ AI友好 - 原生支持矩阵运算和卷积")
    print("✅ 就地计算 - 无需额外存储空间")
    print("✅ 硬件简化 - 存储和计算单元合一")
    
    print("\n🔬 技术特点:")
    print("• 32条指令，4大类别")
    print("• 存储单元既是数据容器，也是计算单元")
    print("• 支持SIMD并行和就地变换")
    print("• 专为AI/ML工作负载优化")
    print("• 体现'存储即计算'的设计哲学")
    
    print("\n🌟 哲学意义:")
    print("• 打破存储与计算的人为分离")
    print("• 体现道家'合一'思想")
    print("• 硬件层面的奥卡姆剃刀")
    print("• 回归计算的本质")


if __name__ == "__main__":
    demonstrate_compute_in_memory()
