// 奥卡姆剃刀CMOS图像传感器芯片
// "如无必要，勿增实体" - 极简相机感光芯片设计

module occam_cmos_pixel (
    // 光电二极管和像素控制
    input wire reset,           // 像素复位
    input wire row_select,      // 行选择
    output wire pixel_out,      // 像素输出
    
    // 模拟信号
    input wire light_intensity, // 光强度输入 (模拟)
    input wire vdd,            // 电源
    input wire vss             // 地
);
    
    // 3T像素结构 (最简CMOS像素)
    // 1. 光电二极管 (Photodiode)
    // 2. 复位晶体管 (Reset)  
    // 3. 源跟随器 (Source Follower)
    // 4. 行选择晶体管 (Row Select)
    
    reg photodiode_charge;     // 光电二极管电荷
    reg pixel_voltage;         // 像素电压
    
    // 光电转换 (简化模型)
    always @(*) begin
        if (reset) begin
            photodiode_charge = 1'b0;  // 复位清零
        end else begin
            // 光强度积分 (实际是电荷积累)
            photodiode_charge = light_intensity;
        end
    end
    
    // 源跟随器 (电压缓冲)
    always @(*) begin
        pixel_voltage = photodiode_charge;
    end
    
    // 行选择输出
    assign pixel_out = row_select ? pixel_voltage : 1'bz;
    
endmodule

module occam_cmos_pixel_array (
    // 像素阵列控制
    input wire clk,
    input wire reset,
    input wire [7:0] row_addr,     // 行地址
    input wire [7:0] col_addr,     // 列地址
    input wire read_enable,        // 读使能
    output reg [7:0] pixel_data,   // 8位像素数据
    
    // 光输入 (简化为数字信号)
    input wire [63:0] light_matrix, // 8×8光强度矩阵
    
    input wire vdd,
    input wire vss
);
    
    // 8×8像素阵列 (64像素)
    parameter ARRAY_SIZE = 8;
    
    wire [ARRAY_SIZE-1:0] row_select;
    wire [ARRAY_SIZE*ARRAY_SIZE-1:0] pixel_outputs;
    
    // 行解码器
    reg [ARRAY_SIZE-1:0] row_decoder;
    always @(*) begin
        row_decoder = 8'h00;
        if (read_enable && row_addr < ARRAY_SIZE) begin
            row_decoder[row_addr] = 1'b1;
        end
    end
    
    assign row_select = row_decoder;
    
    // 像素阵列实例化
    genvar i, j;
    generate
        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin : row
            for (j = 0; j < ARRAY_SIZE; j = j + 1) begin : col
                localparam pixel_id = i * ARRAY_SIZE + j;
                
                occam_cmos_pixel pixel_inst (
                    .reset(reset),
                    .row_select(row_select[i]),
                    .pixel_out(pixel_outputs[pixel_id]),
                    .light_intensity(light_matrix[pixel_id]),
                    .vdd(vdd),
                    .vss(vss)
                );
            end
        end
    endgenerate
    
    // 列多路选择器
    always @(posedge clk) begin
        if (reset) begin
            pixel_data <= 8'h00;
        end else if (read_enable) begin
            // 选择指定列的像素
            if (col_addr < ARRAY_SIZE) begin
                pixel_data <= {7'b0, pixel_outputs[row_addr * ARRAY_SIZE + col_addr]};
            end
        end
    end
    
endmodule

module occam_adc_simple (
    // 简化的模数转换器
    input wire clk,
    input wire reset,
    input wire analog_in,      // 模拟输入
    output reg [7:0] digital_out // 8位数字输出
);
    
    // 简化的逐次逼近ADC
    reg [7:0] dac_value;
    reg [2:0] bit_counter;
    reg conversion_done;
    
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            digital_out <= 8'h00;
            dac_value <= 8'h80;    // 从中间值开始
            bit_counter <= 3'h7;   // 从最高位开始
            conversion_done <= 1'b0;
        end else begin
            if (!conversion_done) begin
                // 逐次逼近算法
                if (analog_in) begin
                    // 输入高于DAC值，保持当前位为1
                    digital_out[bit_counter] <= 1'b1;
                end else begin
                    // 输入低于DAC值，当前位设为0
                    digital_out[bit_counter] <= 1'b0;
                    dac_value[bit_counter] <= 1'b0;
                end
                
                if (bit_counter == 0) begin
                    conversion_done <= 1'b1;
                end else begin
                    bit_counter <= bit_counter - 1;
                    // 设置下一位为1进行比较
                    if (bit_counter > 0) begin
                        dac_value[bit_counter-1] <= 1'b1;
                    end
                end
            end else begin
                // 转换完成，准备下一次
                dac_value <= 8'h80;
                bit_counter <= 3'h7;
                conversion_done <= 1'b0;
            end
        end
    end
    
endmodule

module occam_timing_generator (
    // 时序发生器
    input wire clk,
    input wire reset,
    input wire start_frame,
    output reg row_clk,        // 行时钟
    output reg col_clk,        // 列时钟
    output reg [7:0] row_addr, // 当前行地址
    output reg [7:0] col_addr, // 当前列地址
    output reg pixel_valid,    // 像素数据有效
    output reg frame_valid     // 帧数据有效
);
    
    parameter ARRAY_SIZE = 8;
    
    reg [3:0] row_counter;
    reg [3:0] col_counter;
    reg [7:0] clk_divider;
    
    // 时钟分频
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            clk_divider <= 8'h00;
            row_clk <= 1'b0;
            col_clk <= 1'b0;
        end else begin
            clk_divider <= clk_divider + 1;
            row_clk <= clk_divider[3];  // 16分频
            col_clk <= clk_divider[1];  // 4分频
        end
    end
    
    // 行列扫描
    always @(posedge row_clk or posedge reset) begin
        if (reset) begin
            row_counter <= 4'h0;
            col_counter <= 4'h0;
            row_addr <= 8'h00;
            col_addr <= 8'h00;
            pixel_valid <= 1'b0;
            frame_valid <= 1'b0;
        end else if (start_frame) begin
            // 列扫描
            if (col_counter < ARRAY_SIZE - 1) begin
                col_counter <= col_counter + 1;
                col_addr <= col_counter + 1;
                pixel_valid <= 1'b1;
            end else begin
                col_counter <= 4'h0;
                col_addr <= 8'h00;
                
                // 行扫描
                if (row_counter < ARRAY_SIZE - 1) begin
                    row_counter <= row_counter + 1;
                    row_addr <= row_counter + 1;
                end else begin
                    row_counter <= 4'h0;
                    row_addr <= 8'h00;
                    frame_valid <= ~frame_valid; // 帧完成标志
                end
            end
        end else begin
            pixel_valid <= 1'b0;
        end
    end
    
endmodule

module occam_cmos_image_sensor (
    // 顶层CMOS图像传感器
    input wire clk,            // 主时钟
    input wire reset,          // 复位
    input wire start_capture,  // 开始捕获
    
    // 光学输入 (简化)
    input wire [63:0] scene_light, // 8×8场景光强
    
    // 数字输出
    output wire [7:0] pixel_data,  // 像素数据
    output wire pixel_valid,       // 数据有效
    output wire frame_valid,       // 帧有效
    output wire [7:0] row_addr,    // 当前行
    output wire [7:0] col_addr,    // 当前列
    
    // 电源
    input wire vdd,
    input wire vss
);
    
    // 内部信号
    wire [7:0] raw_pixel_data;
    wire [7:0] adc_output;
    wire timing_row_clk, timing_col_clk;
    wire read_enable;
    
    // 时序发生器
    occam_timing_generator timing_gen (
        .clk(clk),
        .reset(reset),
        .start_frame(start_capture),
        .row_clk(timing_row_clk),
        .col_clk(timing_col_clk),
        .row_addr(row_addr),
        .col_addr(col_addr),
        .pixel_valid(pixel_valid),
        .frame_valid(frame_valid)
    );
    
    assign read_enable = pixel_valid;
    
    // 像素阵列
    occam_cmos_pixel_array pixel_array (
        .clk(clk),
        .reset(reset),
        .row_addr(row_addr),
        .col_addr(col_addr),
        .read_enable(read_enable),
        .pixel_data(raw_pixel_data),
        .light_matrix(scene_light),
        .vdd(vdd),
        .vss(vss)
    );
    
    // ADC (模数转换)
    occam_adc_simple adc (
        .clk(clk),
        .reset(reset),
        .analog_in(raw_pixel_data[0]), // 简化：只取最低位
        .digital_out(adc_output)
    );
    
    // 输出像素数据
    assign pixel_data = pixel_valid ? adc_output : 8'h00;
    
endmodule

// 测试平台
module occam_cmos_sensor_testbench;

reg clk, reset, start_capture;
reg [63:0] scene_light;
wire [7:0] pixel_data;
wire pixel_valid, frame_valid;
wire [7:0] row_addr, col_addr;
reg vdd, vss;

// 实例化图像传感器
occam_cmos_image_sensor sensor (
    .clk(clk),
    .reset(reset),
    .start_capture(start_capture),
    .scene_light(scene_light),
    .pixel_data(pixel_data),
    .pixel_valid(pixel_valid),
    .frame_valid(frame_valid),
    .row_addr(row_addr),
    .col_addr(col_addr),
    .vdd(vdd),
    .vss(vss)
);

// 时钟生成
initial begin
    clk = 0;
    forever #5 clk = ~clk; // 100MHz
end

// 电源
initial begin
    vdd = 1'b1;
    vss = 1'b0;
end

// 测试图像 (8×8棋盘格)
initial begin
    scene_light = 64'hAA55AA55AA55AA55; // 棋盘格图案
end

// 测试序列
initial begin
    $display("=== 奥卡姆CMOS图像传感器测试 ===");
    
    // 初始化
    reset = 1;
    start_capture = 0;
    #50 reset = 0;
    
    $display("传感器复位完成");
    $display("输入图像: 8×8棋盘格");
    
    // 开始图像捕获
    #100 start_capture = 1;
    $display("开始图像捕获...");
    
    // 监控像素输出
    integer pixel_count = 0;
    always @(posedge clk) begin
        if (pixel_valid) begin
            $display("像素[%d,%d] = %d", row_addr, col_addr, pixel_data);
            pixel_count = pixel_count + 1;
            
            if (pixel_count >= 64) begin
                $display("✅ 完整帧捕获完成 (64像素)");
                #100;
                $finish;
            end
        end
    end
    
    // 帧完成检测
    always @(posedge frame_valid) begin
        $display("🖼️  帧捕获完成标志");
    end
    
    // 超时保护
    #10000;
    $display("⏰ 测试超时");
    $finish;
end

// 波形监控
initial begin
    $dumpfile("occam_cmos_sensor.vcd");
    $dumpvars(0, occam_cmos_sensor_testbench);
end

endmodule
