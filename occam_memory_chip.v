// 奥卡姆剃刀存储芯片 - 极简SRAM设计
// "如无必要，勿增实体" - 只保留最基本的存储功能

module occam_memory_chip (
    // 基本信号
    input wire clk,
    input wire reset_n,
    input wire chip_enable,
    input wire write_enable,
    
    // 地址和数据
    input wire [9:0] address,     // 1KB地址空间 (2^10 = 1024字节)
    input wire [7:0] data_in,     // 8位数据输入
    output reg [7:0] data_out,    // 8位数据输出
    
    // 状态输出
    output wire ready             // 就绪信号
);

// 存储阵列 - 1KB SRAM
reg [7:0] memory_array [0:1023];

// 简单的读写控制
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        data_out <= 8'h00;
        // 可选：清零所有存储器
        // for (int i = 0; i < 1024; i++) memory_array[i] <= 8'h00;
    end else if (chip_enable) begin
        if (write_enable) begin
            // 写操作
            memory_array[address] <= data_in;
        end else begin
            // 读操作
            data_out <= memory_array[address];
        end
    end
end

// 就绪信号 - 始终就绪（同步SRAM）
assign ready = chip_enable;

endmodule

// 存储控制器 - 简化的内存管理
module occam_memory_controller (
    input wire clk,
    input wire reset_n,
    
    // CPU接口
    input wire [15:0] cpu_address,
    input wire [7:0] cpu_data_in,
    output reg [7:0] cpu_data_out,
    input wire cpu_read,
    input wire cpu_write,
    output reg cpu_ready,
    
    // 存储芯片接口
    output reg [9:0] mem_address,
    output reg [7:0] mem_data_in,
    input wire [7:0] mem_data_out,
    output reg mem_chip_enable,
    output reg mem_write_enable,
    input wire mem_ready
);

// 地址映射 - 只使用低10位
always @(*) begin
    mem_address = cpu_address[9:0];
    mem_data_in = cpu_data_in;
    mem_chip_enable = cpu_read | cpu_write;
    mem_write_enable = cpu_write;
end

// 数据路径
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        cpu_data_out <= 8'h00;
        cpu_ready <= 1'b0;
    end else begin
        cpu_data_out <= mem_data_out;
        cpu_ready <= mem_ready;
    end
end

endmodule

// 完整的存储系统
module occam_memory_system (
    input wire clk,
    input wire reset_n,
    
    // CPU接口
    input wire [15:0] address,
    input wire [7:0] data_in,
    output wire [7:0] data_out,
    input wire read_enable,
    input wire write_enable,
    output wire ready
);

// 内部信号
wire [9:0] mem_addr;
wire [7:0] mem_data_in, mem_data_out;
wire mem_ce, mem_we, mem_ready;

// 存储控制器实例
occam_memory_controller controller (
    .clk(clk),
    .reset_n(reset_n),
    .cpu_address(address),
    .cpu_data_in(data_in),
    .cpu_data_out(data_out),
    .cpu_read(read_enable),
    .cpu_write(write_enable),
    .cpu_ready(ready),
    .mem_address(mem_addr),
    .mem_data_in(mem_data_in),
    .mem_data_out(mem_data_out),
    .mem_chip_enable(mem_ce),
    .mem_write_enable(mem_we),
    .mem_ready(mem_ready)
);

// 存储芯片实例
occam_memory_chip memory (
    .clk(clk),
    .reset_n(reset_n),
    .chip_enable(mem_ce),
    .write_enable(mem_we),
    .address(mem_addr),
    .data_in(mem_data_in),
    .data_out(mem_data_out),
    .ready(mem_ready)
);

endmodule

// 测试平台
module occam_memory_testbench;

reg clk, reset_n;
reg [15:0] address;
reg [7:0] data_in;
wire [7:0] data_out;
reg read_enable, write_enable;
wire ready;

// 实例化存储系统
occam_memory_system dut (
    .clk(clk),
    .reset_n(reset_n),
    .address(address),
    .data_in(data_in),
    .data_out(data_out),
    .read_enable(read_enable),
    .write_enable(write_enable),
    .ready(ready)
);

// 时钟生成
initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// 测试序列
initial begin
    $display("=== 奥卡姆存储芯片测试 ===");
    
    // 初始化
    reset_n = 0;
    address = 16'h0000;
    data_in = 8'h00;
    read_enable = 0;
    write_enable = 0;
    
    // 复位
    #20 reset_n = 1;
    #10;
    
    // 测试写操作
    $display("测试写操作...");
    address = 16'h0100;  // 地址256
    data_in = 8'hAA;     // 数据0xAA
    write_enable = 1;
    #10 write_enable = 0;
    #10;
    
    // 测试读操作
    $display("测试读操作...");
    address = 16'h0100;  // 同一地址
    read_enable = 1;
    #10 read_enable = 0;
    #10;
    
    if (data_out == 8'hAA) begin
        $display("✅ 读写测试通过: 写入0xAA, 读出0x%02X", data_out);
    end else begin
        $display("❌ 读写测试失败: 期望0xAA, 实际0x%02X", data_out);
    end
    
    // 测试多个地址
    $display("测试多地址访问...");
    for (int i = 0; i < 8; i++) begin
        // 写入
        address = i;
        data_in = i * 16;  // 0x00, 0x10, 0x20, ...
        write_enable = 1;
        #10 write_enable = 0;
        #10;
        
        // 读出验证
        read_enable = 1;
        #10 read_enable = 0;
        #10;
        
        $display("地址%d: 写入0x%02X, 读出0x%02X", i, i*16, data_out);
    end
    
    $display("=== 测试完成 ===");
    $finish;
end

// 波形监控
initial begin
    $dumpfile("occam_memory.vcd");
    $dumpvars(0, occam_memory_testbench);
end

endmodule
