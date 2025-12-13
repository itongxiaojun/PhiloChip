// 奥卡姆剃刀SSD控制器芯片 - 极简固态硬盘控制器
// "如无必要，勿增实体" - 只保留最基本的SSD功能

module occam_ssd_controller (
    // 系统信号
    input wire clk,              // 100MHz系统时钟
    input wire reset_n,          // 复位信号
    
    // SATA接口 (简化版)
    input wire sata_rx_clk,      // SATA接收时钟
    input wire sata_rx_data,     // SATA接收数据
    output reg sata_tx_clk,      // SATA发送时钟  
    output reg sata_tx_data,     // SATA发送数据
    
    // NAND Flash接口
    output reg [7:0] nand_cmd,   // NAND命令
    output reg [15:0] nand_addr, // NAND地址
    inout wire [7:0] nand_data,  // NAND数据总线
    output reg nand_ce_n,        // NAND片选
    output reg nand_we_n,        // NAND写使能
    output reg nand_re_n,        // NAND读使能
    input wire nand_rb_n,        // NAND就绪/忙信号
    
    // 状态指示
    output reg power_led,        // 电源指示灯
    output reg activity_led      // 活动指示灯
);

// SSD控制器状态机
typedef enum reg [2:0] {
    IDLE     = 3'b000,
    READ     = 3'b001, 
    WRITE    = 3'b010,
    ERASE    = 3'b011,
    ERROR    = 3'b100
} ssd_state_t;

ssd_state_t current_state, next_state;

// 内部寄存器
reg [31:0] lba_address;          // 逻辑块地址
reg [15:0] sector_count;         // 扇区计数
reg [7:0] command_reg;           // 命令寄存器
reg [7:0] status_reg;            // 状态寄存器
reg [7:0] data_buffer [0:511];   // 512字节数据缓冲区
reg [8:0] buffer_index;          // 缓冲区索引

// NAND Flash参数
parameter NAND_PAGE_SIZE = 512;  // 页大小512字节
parameter NAND_BLOCK_SIZE = 32;  // 块大小32页
parameter NAND_TOTAL_BLOCKS = 1024; // 总块数1024

// 简化的地址映射表 (LBA到物理地址)
reg [15:0] address_map [0:1023]; // 1024个逻辑块映射

// 状态机时序逻辑
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        current_state <= IDLE;
        power_led <= 1'b1;
        activity_led <= 1'b0;
    end else begin
        current_state <= next_state;
    end
end

// 状态机组合逻辑
always @(*) begin
    next_state = current_state;
    
    case (current_state)
        IDLE: begin
            if (command_reg == 8'h20) // READ命令
                next_state = READ;
            else if (command_reg == 8'h30) // WRITE命令
                next_state = WRITE;
            else if (command_reg == 8'h60) // ERASE命令
                next_state = ERASE;
        end
        
        READ: begin
            if (nand_rb_n) // NAND操作完成
                next_state = IDLE;
        end
        
        WRITE: begin
            if (nand_rb_n) // NAND操作完成
                next_state = IDLE;
        end
        
        ERASE: begin
            if (nand_rb_n) // NAND操作完成
                next_state = IDLE;
        end
        
        ERROR: begin
            next_state = IDLE; // 简单错误恢复
        end
    endcase
end

// NAND Flash控制逻辑
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        nand_ce_n <= 1'b1;
        nand_we_n <= 1'b1;
        nand_re_n <= 1'b1;
        nand_cmd <= 8'h00;
        nand_addr <= 16'h0000;
        buffer_index <= 9'h000;
        activity_led <= 1'b0;
    end else begin
        case (current_state)
            IDLE: begin
                nand_ce_n <= 1'b1;
                activity_led <= 1'b0;
            end
            
            READ: begin
                activity_led <= 1'b1;
                nand_ce_n <= 1'b0;
                
                // 简化的NAND读序列
                nand_cmd <= 8'h00;      // READ命令
                nand_addr <= address_map[lba_address[9:0]]; // 物理地址
                nand_re_n <= 1'b0;      // 开始读
                
                // 读取数据到缓冲区 (简化)
                if (buffer_index < NAND_PAGE_SIZE) begin
                    data_buffer[buffer_index] <= nand_data;
                    buffer_index <= buffer_index + 1;
                end
            end
            
            WRITE: begin
                activity_led <= 1'b1;
                nand_ce_n <= 1'b0;
                
                // 简化的NAND写序列
                nand_cmd <= 8'h80;      // PROGRAM命令
                nand_addr <= address_map[lba_address[9:0]]; // 物理地址
                nand_we_n <= 1'b0;      // 开始写
                
                // 从缓冲区写入数据 (简化)
                if (buffer_index < NAND_PAGE_SIZE) begin
                    buffer_index <= buffer_index + 1;
                end
            end
            
            ERASE: begin
                activity_led <= 1'b1;
                nand_ce_n <= 1'b0;
                
                // 简化的NAND擦除序列
                nand_cmd <= 8'h60;      // ERASE命令
                nand_addr <= address_map[lba_address[9:0]]; // 物理地址
            end
        endcase
    end
end

// 简化的SATA协议处理
always @(posedge sata_rx_clk or negedge reset_n) begin
    if (!reset_n) begin
        command_reg <= 8'h00;
        lba_address <= 32'h00000000;
        sector_count <= 16'h0000;
    end else begin
        // 极简SATA命令解析 (实际需要复杂的协议栈)
        if (sata_rx_data) begin
            // 假设接收到简化的命令格式
            command_reg <= 8'h20; // 默认READ命令
            lba_address <= 32'h00000001; // 默认地址
            sector_count <= 16'h0001; // 默认1扇区
        end
    end
end

// 简化的SATA数据发送
always @(posedge clk) begin
    if (current_state == READ && buffer_index >= NAND_PAGE_SIZE) begin
        sata_tx_clk <= clk;
        sata_tx_data <= |data_buffer[buffer_index[7:0]]; // 简化数据发送
    end else begin
        sata_tx_clk <= 1'b0;
        sata_tx_data <= 1'b0;
    end
end

// 地址映射表初始化 (简化的静态映射)
integer i;
initial begin
    for (i = 0; i < 1024; i = i + 1) begin
        address_map[i] = i; // 1:1映射，实际需要磨损均衡
    end
end

endmodule

// 简化的NAND Flash模型 (用于仿真)
module nand_flash_model (
    input wire [7:0] cmd,
    input wire [15:0] addr,
    inout wire [7:0] data,
    input wire ce_n,
    input wire we_n,
    input wire re_n,
    output reg rb_n
);

// 简化的NAND存储阵列
reg [7:0] nand_memory [0:32767]; // 32KB存储空间

// 简化的NAND操作
always @(*) begin
    if (!ce_n) begin
        if (!we_n) begin
            // 写操作
            nand_memory[addr] = data;
            rb_n = 1'b0; // 忙
            #100 rb_n = 1'b1; // 100ns后完成
        end else if (!re_n) begin
            // 读操作
            rb_n = 1'b0; // 忙
            #50 rb_n = 1'b1; // 50ns后完成
        end
    end else begin
        rb_n = 1'b1; // 空闲
    end
end

// 数据输出
assign data = (!ce_n && !re_n) ? nand_memory[addr] : 8'hZZ;

endmodule

// SSD系统测试平台
module occam_ssd_testbench;

reg clk, reset_n;
reg sata_rx_clk, sata_rx_data;
wire sata_tx_clk, sata_tx_data;
wire [7:0] nand_cmd;
wire [15:0] nand_addr;
wire [7:0] nand_data;
wire nand_ce_n, nand_we_n, nand_re_n, nand_rb_n;
wire power_led, activity_led;

// SSD控制器实例
occam_ssd_controller ssd_ctrl (
    .clk(clk),
    .reset_n(reset_n),
    .sata_rx_clk(sata_rx_clk),
    .sata_rx_data(sata_rx_data),
    .sata_tx_clk(sata_tx_clk),
    .sata_tx_data(sata_tx_data),
    .nand_cmd(nand_cmd),
    .nand_addr(nand_addr),
    .nand_data(nand_data),
    .nand_ce_n(nand_ce_n),
    .nand_we_n(nand_we_n),
    .nand_re_n(nand_re_n),
    .nand_rb_n(nand_rb_n),
    .power_led(power_led),
    .activity_led(activity_led)
);

// NAND Flash模型实例
nand_flash_model nand_flash (
    .cmd(nand_cmd),
    .addr(nand_addr),
    .data(nand_data),
    .ce_n(nand_ce_n),
    .we_n(nand_we_n),
    .re_n(nand_re_n),
    .rb_n(nand_rb_n)
);

// 时钟生成
initial begin
    clk = 0;
    forever #5 clk = ~clk; // 100MHz
end

initial begin
    sata_rx_clk = 0;
    forever #3.33 sata_rx_clk = ~sata_rx_clk; // 150MHz
end

// 测试序列
initial begin
    $display("=== 奥卡姆SSD控制器测试 ===");
    
    // 初始化
    reset_n = 0;
    sata_rx_data = 0;
    
    // 复位
    #50 reset_n = 1;
    $display("SSD控制器复位完成");
    
    // 模拟SATA读命令
    #100;
    $display("发送SATA读命令...");
    sata_rx_data = 1;
    #20 sata_rx_data = 0;
    
    // 等待读操作完成
    wait(activity_led == 1);
    $display("SSD开始读操作，活动LED点亮");
    
    wait(activity_led == 0);
    $display("SSD读操作完成，活动LED熄灭");
    
    #1000;
    $display("=== SSD测试完成 ===");
    $finish;
end

// 波形监控
initial begin
    $dumpfile("occam_ssd.vcd");
    $dumpvars(0, occam_ssd_testbench);
end

endmodule
