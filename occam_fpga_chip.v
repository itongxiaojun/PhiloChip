// 奥卡姆剃刀FPGA芯片 - 极简8指令CPU
// "如无必要，勿增实体" - 威廉·奥卡姆 (1287-1347)
// 
// 设计理念：每条指令都有存在的必要性，无法再简化
// 硬件资源：<1000 LUT，适合小型FPGA

module occam_fpga_chip (
    input wire clk,
    input wire reset,
    input wire [7:0] data_in,
    output reg [7:0] data_out,
    output reg halt
);

// 8条必要指令 - 奥卡姆剃刀原则
parameter [2:0] 
    LOAD  = 3'b000,  // 获取 - 必要性：数据输入
    STORE = 3'b001,  // 存储 - 必要性：数据输出  
    ADD   = 3'b010,  // 加法 - 必要性：基础运算
    SUB   = 3'b011,  // 减法 - 必要性：比较判断
    AND   = 3'b100,  // 与运算 - 必要性：逻辑处理
    JZ    = 3'b101,  // 零跳转 - 必要性：条件控制
    JMP   = 3'b110,  // 跳转 - 必要性：循环控制
    HALT  = 3'b111;  // 停机 - 必要性：程序结束

// 极简硬件资源
reg [7:0] acc;           // 累加器
reg [7:0] memory [0:255]; // 256字节内存
reg [7:0] pc;            // 程序计数器
reg [7:0] instruction;   // 当前指令

// 指令解码
wire [2:0] opcode = instruction[7:5];
wire [4:0] address = instruction[4:0];

always @(posedge clk or posedge reset) begin
    if (reset) begin
        pc <= 0;
        acc <= 0;
        halt <= 0;
        data_out <= 0;
    end else if (!halt) begin
        instruction <= memory[pc];
        
        case (opcode)
            LOAD:  acc <= memory[address];
            STORE: begin
                memory[address] <= acc;
                data_out <= acc;
            end
            ADD:   acc <= acc + memory[address];
            SUB:   acc <= acc - memory[address];
            AND:   acc <= acc & memory[address];
            JZ:    pc <= (acc == 0) ? address : pc + 1;
            JMP:   pc <= address;
            HALT:  halt <= 1;
        endcase
        
        if (opcode != JZ && opcode != JMP && opcode != HALT)
            pc <= pc + 1;
    end
end

// 程序加载接口
reg [7:0] load_addr;
always @(posedge clk) begin
    if (reset) begin
        load_addr <= 0;
        // 示例程序：计算1+2+3=6
        memory[0] <= {LOAD, 5'h10};   // LOAD 16  ; acc = 1
        memory[1] <= {ADD,  5'h11};   // ADD  17  ; acc = 1+2=3  
        memory[2] <= {ADD,  5'h12};   // ADD  18  ; acc = 3+3=6
        memory[3] <= {STORE,5'h13};   // STORE 19 ; mem[19] = 6
        memory[4] <= {HALT, 5'h00};   // HALT
        
        // 数据区
        memory[16] <= 8'd1;  // 常数1
        memory[17] <= 8'd2;  // 常数2  
        memory[18] <= 8'd3;  // 常数3
        memory[19] <= 8'd0;  // 结果存储
    end
end

endmodule

// 测试平台
module occam_fpga_testbench;
    reg clk, reset;
    wire [7:0] data_out;
    wire halt;
    
    occam_fpga_chip cpu (
        .clk(clk),
        .reset(reset), 
        .data_in(8'h00),
        .data_out(data_out),
        .halt(halt)
    );
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    initial begin
        reset = 1;
        #10 reset = 0;
        
        wait(halt);
        $display("计算完成: 1+2+3 = %d", data_out);
        $finish;
    end
endmodule
