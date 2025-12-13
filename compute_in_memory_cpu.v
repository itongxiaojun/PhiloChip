
// 存算一体存储单元 (Compute-in-Memory Cell)
module cim_cell #(
    parameter DATA_WIDTH = 32
)(
    input  wire clk,
    input  wire rst_n,
    input  wire [DATA_WIDTH-1:0] data_in,
    input  wire [3:0] op_code,        // 操作码
    input  wire write_en,
    input  wire compute_en,
    output reg  [DATA_WIDTH-1:0] data_out,
    output reg  [DATA_WIDTH-1:0] stored_data
);

    // 操作码定义
    localparam OP_STORE     = 4'h0;
    localparam OP_STORE_ADD = 4'h1;
    localparam OP_STORE_SUB = 4'h2;
    localparam OP_STORE_MUL = 4'h3;
    localparam OP_STORE_AND = 4'h4;
    localparam OP_STORE_OR  = 4'h5;
    localparam OP_STORE_XOR = 4'h6;
    localparam OP_INPLACE_INC = 4'h7;
    
    // 存算一体逻辑
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            stored_data <= 0;
            data_out <= 0;
        end else if (write_en || compute_en) begin
            case (op_code)
                OP_STORE:     stored_data <= data_in;
                OP_STORE_ADD: stored_data <= stored_data + data_in;
                OP_STORE_SUB: stored_data <= stored_data - data_in;
                OP_STORE_MUL: stored_data <= stored_data * data_in;
                OP_STORE_AND: stored_data <= stored_data & data_in;
                OP_STORE_OR:  stored_data <= stored_data | data_in;
                OP_STORE_XOR: stored_data <= stored_data ^ data_in;
                OP_INPLACE_INC: stored_data <= stored_data + 1;
                default:      stored_data <= stored_data;
            endcase
            data_out <= stored_data;
        end
    end
    
endmodule

// 存算一体阵列 (CIM Array)
module cim_array #(
    parameter ARRAY_SIZE = 64,
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 6
)(
    input  wire clk,
    input  wire rst_n,
    input  wire [ADDR_WIDTH-1:0] addr,
    input  wire [DATA_WIDTH-1:0] data_in,
    input  wire [3:0] op_code,
    input  wire write_en,
    input  wire compute_en,
    input  wire array_op_en,              // 阵列操作使能
    output wire [DATA_WIDTH-1:0] data_out,
    output wire [DATA_WIDTH-1:0] array_result
);

    // 存储阵列
    wire [DATA_WIDTH-1:0] cell_data_out [ARRAY_SIZE-1:0];
    wire [DATA_WIDTH-1:0] cell_stored_data [ARRAY_SIZE-1:0];
    
    // 生成存储单元阵列
    genvar i;
    generate
        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin : cell_array
            wire cell_en = (addr == i) || array_op_en;
            
            cim_cell #(.DATA_WIDTH(DATA_WIDTH)) cell_inst (
                .clk(clk),
                .rst_n(rst_n),
                .data_in(data_in),
                .op_code(op_code),
                .write_en(write_en && cell_en),
                .compute_en(compute_en && cell_en),
                .data_out(cell_data_out[i]),
                .stored_data(cell_stored_data[i])
            );
        end
    endgenerate
    
    // 输出选择
    assign data_out = cell_data_out[addr];
    
    // 阵列归约运算 (简化版求和)
    reg [DATA_WIDTH-1:0] sum_result;
    integer j;
    always @(*) begin
        sum_result = 0;
        for (j = 0; j < ARRAY_SIZE; j = j + 1) begin
            sum_result = sum_result + cell_stored_data[j];
        end
    end
    assign array_result = sum_result;
    
endmodule

// 存算一体CPU顶层模块
module compute_in_memory_cpu #(
    parameter ARRAY_SIZE = 64,
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 6
)(
    input  wire clk,
    input  wire rst_n,
    input  wire [31:0] instruction,
    input  wire inst_valid,
    output reg  [DATA_WIDTH-1:0] result,
    output reg  result_valid
);

    // 指令解码
    wire [4:0]  opcode = instruction[31:27];
    wire [ADDR_WIDTH-1:0] addr = instruction[26:21];
    wire [DATA_WIDTH-1:0] immediate = instruction[20:0];
    
    // 控制信号
    reg write_en, compute_en, array_op_en;
    reg [3:0] op_code;
    
    // 存算一体阵列实例
    cim_array #(
        .ARRAY_SIZE(ARRAY_SIZE),
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) cim_array_inst (
        .clk(clk),
        .rst_n(rst_n),
        .addr(addr),
        .data_in(immediate),
        .op_code(op_code),
        .write_en(write_en),
        .compute_en(compute_en),
        .array_op_en(array_op_en),
        .data_out(result),
        .array_result()
    );
    
    // 指令执行控制
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            write_en <= 0;
            compute_en <= 0;
            array_op_en <= 0;
            op_code <= 0;
            result_valid <= 0;
        end else if (inst_valid) begin
            case (opcode)
                5'h01: begin // STORE_ADD
                    op_code <= 4'h1;
                    write_en <= 1;
                    compute_en <= 1;
                    array_op_en <= 0;
                end
                5'h02: begin // STORE_SUB
                    op_code <= 4'h2;
                    write_en <= 1;
                    compute_en <= 1;
                    array_op_en <= 0;
                end
                5'h10: begin // ARRAY_ADD
                    op_code <= 4'h1;
                    write_en <= 0;
                    compute_en <= 1;
                    array_op_en <= 1;
                end
                default: begin
                    write_en <= 0;
                    compute_en <= 0;
                    array_op_en <= 0;
                end
            endcase
            result_valid <= 1;
        end else begin
            write_en <= 0;
            compute_en <= 0;
            array_op_en <= 0;
            result_valid <= 0;
        end
    end
    
endmodule
