// SSD存储晶粒数字控制部分 - 可用Verilog实现
// 注意：这只是数字控制逻辑，不包括模拟存储单元

module ssd_digital_controller (
    // 系统信号
    input wire clk,
    input wire reset_n,
    
    // NAND接口 (标准8位)
    input wire [7:0] io_data_in,
    output reg [7:0] io_data_out,
    input wire io_oe_n,        // 输出使能
    input wire io_we_n,        // 写使能
    input wire io_re_n,        // 读使能
    input wire ce_n,           // 片选
    output reg rb_n,           // 就绪/忙
    
    // 内部存储阵列接口 (连接模拟部分)
    output reg [9:0] row_addr,     // 行地址 (1024行)
    output reg [5:0] col_addr,     // 列地址 (64列)
    output reg [1:0] layer_sel,    // 层选择 (4层3D)
    output reg read_enable,        // 读使能
    output reg program_enable,     // 编程使能
    output reg erase_enable,       // 擦除使能
    input wire [7:0] cell_data_out, // 存储单元数据输出
    output reg [7:0] cell_data_in,  // 存储单元数据输入
    input wire operation_done      // 操作完成信号
);

// NAND Flash命令定义
parameter CMD_READ1        = 8'h00;
parameter CMD_READ2        = 8'h30;
parameter CMD_PROGRAM1     = 8'h80;
parameter CMD_PROGRAM2     = 8'h10;
parameter CMD_ERASE1       = 8'h60;
parameter CMD_ERASE2       = 8'hD0;
parameter CMD_READ_STATUS  = 8'h70;
parameter CMD_RESET        = 8'hFF;

// 状态机定义
typedef enum reg [3:0] {
    IDLE           = 4'h0,
    CMD_PHASE      = 4'h1,
    ADDR_PHASE     = 4'h2,
    DATA_PHASE     = 4'h3,
    READ_OPERATION = 4'h4,
    PROG_OPERATION = 4'h5,
    ERASE_OPERATION= 4'h6,
    STATUS_READ    = 4'h7,
    BUSY           = 4'h8
} nand_state_t;

nand_state_t current_state, next_state;

// 内部寄存器
reg [7:0] command_reg;
reg [39:0] address_reg;        // 5字节地址
reg [2:0] addr_byte_count;
reg [10:0] data_byte_count;    // 2KB页计数
reg [7:0] status_reg;
reg [7:0] page_buffer [0:2047]; // 2KB页缓冲

// 地址解码
always @(*) begin
    row_addr = address_reg[19:10];    // 行地址
    col_addr = address_reg[9:4];      // 列地址  
    layer_sel = address_reg[3:2];     // 层选择
end

// 状态机时序逻辑
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        current_state <= IDLE;
        rb_n <= 1'b1;  // 就绪
        status_reg <= 8'h40; // 就绪状态
    end else begin
        current_state <= next_state;
    end
end

// 状态机组合逻辑
always @(*) begin
    next_state = current_state;
    
    case (current_state)
        IDLE: begin
            if (!ce_n && !io_we_n) begin
                next_state = CMD_PHASE;
            end
        end
        
        CMD_PHASE: begin
            case (command_reg)
                CMD_READ1: next_state = ADDR_PHASE;
                CMD_PROGRAM1: next_state = ADDR_PHASE;
                CMD_ERASE1: next_state = ADDR_PHASE;
                CMD_READ_STATUS: next_state = STATUS_READ;
                CMD_RESET: next_state = IDLE;
                default: next_state = IDLE;
            endcase
        end
        
        ADDR_PHASE: begin
            if (addr_byte_count >= 5) begin
                case (command_reg)
                    CMD_READ1: next_state = read_OPERATION;
                    CMD_PROGRAM1: next_state = DATA_PHASE;
                    CMD_ERASE1: next_state = ERASE_OPERATION;
                endcase
            end
        end
        
        DATA_PHASE: begin
            if (data_byte_count >= 2048) begin
                next_state = PROG_OPERATION;
            end
        end
        
        READ_OPERATION: begin
            if (operation_done) begin
                next_state = IDLE;
            end
        end
        
        PROG_OPERATION: begin
            if (operation_done) begin
                next_state = IDLE;
            end
        end
        
        ERASE_OPERATION: begin
            if (operation_done) begin
                next_state = IDLE;
            end
        end
        
        STATUS_READ: begin
            next_state = IDLE;
        end
    endcase
end

// 命令和地址接收
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        command_reg <= 8'h00;
        address_reg <= 40'h0000000000;
        addr_byte_count <= 3'h0;
        data_byte_count <= 11'h000;
    end else begin
        case (current_state)
            CMD_PHASE: begin
                if (!ce_n && !io_we_n) begin
                    command_reg <= io_data_in;
                end
            end
            
            ADDR_PHASE: begin
                if (!ce_n && !io_we_n) begin
                    address_reg <= {address_reg[31:0], io_data_in};
                    addr_byte_count <= addr_byte_count + 1;
                end
            end
            
            DATA_PHASE: begin
                if (!ce_n && !io_we_n) begin
                    page_buffer[data_byte_count] <= io_data_in;
                    data_byte_count <= data_byte_count + 1;
                end
            end
            
            default: begin
                addr_byte_count <= 3'h0;
                data_byte_count <= 11'h000;
            end
        endcase
    end
end

// 存储操作控制
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        read_enable <= 1'b0;
        program_enable <= 1'b0;
        erase_enable <= 1'b0;
        cell_data_in <= 8'h00;
        rb_n <= 1'b1;
    end else begin
        case (current_state)
            read_OPERATION: begin
                read_enable <= 1'b1;
                rb_n <= 1'b0; // 忙
                if (operation_done) begin
                    read_enable <= 1'b0;
                    rb_n <= 1'b1; // 就绪
                end
            end
            
            PROG_OPERATION: begin
                program_enable <= 1'b1;
                cell_data_in <= page_buffer[data_byte_count];
                rb_n <= 1'b0; // 忙
                if (operation_done) begin
                    program_enable <= 1'b0;
                    rb_n <= 1'b1; // 就绪
                end
            end
            
            ERASE_OPERATION: begin
                erase_enable <= 1'b1;
                rb_n <= 1'b0; // 忙
                if (operation_done) begin
                    erase_enable <= 1'b0;
                    rb_n <= 1'b1; // 就绪
                end
            end
            
            default: begin
                read_enable <= 1'b0;
                program_enable <= 1'b0;
                erase_enable <= 1'b0;
                rb_n <= 1'b1; // 就绪
            end
        endcase
    end
end

// 数据输出控制
always @(*) begin
    if (!ce_n && !io_re_n) begin
        case (current_state)
            read_OPERATION: io_data_out = cell_data_out;
            STATUS_READ: io_data_out = status_reg;
            default: io_data_out = 8'hFF;
        endcase
    end else begin
        io_data_out = 8'hZZ; // 高阻态
    end
end

endmodule
