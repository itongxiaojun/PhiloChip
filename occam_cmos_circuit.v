// 奥卡姆剃刀CMOS电路设计
// "如无必要，勿增实体" - 只保留最基本的CMOS逻辑门

module occam_cmos_inverter (
    input wire a,
    output wire y,
    input wire vdd,
    input wire vss
);
    // 最基本的CMOS反相器
    // PMOS: 当a=0时导通，y=VDD
    // NMOS: 当a=1时导通，y=VSS
    
    supply1 vdd_rail;
    supply0 vss_rail;
    
    pmos p1 (y, vdd_rail, a);  // PMOS管
    nmos n1 (y, vss_rail, a);  // NMOS管
    
endmodule

module occam_cmos_nand2 (
    input wire a,
    input wire b, 
    output wire y,
    input wire vdd,
    input wire vss
);
    // 2输入NAND门 - CMOS基本逻辑门
    
    supply1 vdd_rail;
    supply0 vss_rail;
    
    // PMOS网络 (并联) - 任一输入为0则输出为1
    pmos p1 (y, vdd_rail, a);
    pmos p2 (y, vdd_rail, b);
    
    // NMOS网络 (串联) - 两输入都为1则输出为0
    wire n_mid;
    nmos n1 (n_mid, vss_rail, a);
    nmos n2 (y, n_mid, b);
    
endmodule

module occam_cmos_nor2 (
    input wire a,
    input wire b,
    output wire y,
    input wire vdd, 
    input wire vss
);
    // 2输入NOR门
    
    supply1 vdd_rail;
    supply0 vss_rail;
    
    // PMOS网络 (串联) - 两输入都为0则输出为1
    wire p_mid;
    pmos p1 (y, p_mid, a);
    pmos p2 (p_mid, vdd_rail, b);
    
    // NMOS网络 (并联) - 任一输入为1则输出为0
    nmos n1 (y, vss_rail, a);
    nmos n2 (y, vss_rail, b);
    
endmodule

module occam_cmos_and2 (
    input wire a,
    input wire b,
    output wire y,
    input wire vdd,
    input wire vss
);
    // 2输入AND门 = NAND + INV
    
    wire nand_out;
    
    occam_cmos_nand2 u_nand (
        .a(a), .b(b), .y(nand_out),
        .vdd(vdd), .vss(vss)
    );
    
    occam_cmos_inverter u_inv (
        .a(nand_out), .y(y),
        .vdd(vdd), .vss(vss)
    );
    
endmodule

module occam_cmos_or2 (
    input wire a,
    input wire b,
    output wire y,
    input wire vdd,
    input wire vss
);
    // 2输入OR门 = NOR + INV
    
    wire nor_out;
    
    occam_cmos_nor2 u_nor (
        .a(a), .b(b), .y(nor_out),
        .vdd(vdd), .vss(vss)
    );
    
    occam_cmos_inverter u_inv (
        .a(nor_out), .y(y),
        .vdd(vdd), .vss(vss)
    );
    
endmodule

module occam_cmos_xor2 (
    input wire a,
    input wire b,
    output wire y,
    input wire vdd,
    input wire vss
);
    // 2输入XOR门 - 传输门实现
    
    wire a_n, b_n;
    wire t1, t2;
    
    // 反相器
    occam_cmos_inverter inv_a (.a(a), .y(a_n), .vdd(vdd), .vss(vss));
    occam_cmos_inverter inv_b (.a(b), .y(b_n), .vdd(vdd), .vss(vss));
    
    // 传输门实现XOR
    // y = a'b + ab'
    occam_cmos_and2 and1 (.a(a_n), .b(b), .y(t1), .vdd(vdd), .vss(vss));
    occam_cmos_and2 and2 (.a(a), .b(b_n), .y(t2), .vdd(vdd), .vss(vss));
    occam_cmos_or2 or1 (.a(t1), .b(t2), .y(y), .vdd(vdd), .vss(vss));
    
endmodule

module occam_cmos_dff (
    input wire clk,
    input wire d,
    output reg q,
    output wire q_n,
    input wire vdd,
    input wire vss
);
    // D触发器 - 主从结构
    
    wire clk_n;
    wire master_out, master_out_n;
    
    occam_cmos_inverter clk_inv (
        .a(clk), .y(clk_n), .vdd(vdd), .vss(vss)
    );
    
    // 主锁存器
    occam_cmos_latch master (
        .clk(clk_n), .d(d), 
        .q(master_out), .q_n(master_out_n),
        .vdd(vdd), .vss(vss)
    );
    
    // 从锁存器  
    occam_cmos_latch slave (
        .clk(clk), .d(master_out),
        .q(q), .q_n(q_n),
        .vdd(vdd), .vss(vss)
    );
    
endmodule

module occam_cmos_latch (
    input wire clk,
    input wire d,
    output wire q,
    output wire q_n,
    input wire vdd,
    input wire vss
);
    // 基本锁存器
    
    wire clk_n, d_n;
    wire t1, t2;
    
    occam_cmos_inverter inv_clk (.a(clk), .y(clk_n), .vdd(vdd), .vss(vss));
    occam_cmos_inverter inv_d (.a(d), .y(d_n), .vdd(vdd), .vss(vss));
    
    // 传输门
    occam_transmission_gate tg1 (.in(d), .out(t1), .ctrl(clk), .ctrl_n(clk_n), .vdd(vdd), .vss(vss));
    
    // 反馈反相器对
    occam_cmos_inverter inv1 (.a(t1), .y(q_n), .vdd(vdd), .vss(vss));
    occam_cmos_inverter inv2 (.a(q_n), .y(q), .vdd(vdd), .vss(vss));
    
    // 反馈传输门
    occam_transmission_gate tg2 (.in(q), .out(t1), .ctrl(clk_n), .ctrl(clk), .vdd(vdd), .vss(vss));
    
endmodule

module occam_transmission_gate (
    input wire in,
    output wire out,
    input wire ctrl,
    input wire ctrl_n,
    input wire vdd,
    input wire vss
);
    // CMOS传输门
    
    supply1 vdd_rail;
    supply0 vss_rail;
    
    pmos p1 (out, in, ctrl_n);  // PMOS用反向控制
    nmos n1 (out, in, ctrl);    // NMOS用正向控制
    
endmodule

module occam_cmos_adder (
    input wire a,
    input wire b, 
    input wire cin,
    output wire sum,
    output wire cout,
    input wire vdd,
    input wire vss
);
    // 1位全加器
    
    wire xor1_out, and1_out, and2_out;
    
    // sum = a ⊕ b ⊕ cin
    occam_cmos_xor2 xor1 (.a(a), .b(b), .y(xor1_out), .vdd(vdd), .vss(vss));
    occam_cmos_xor2 xor2 (.a(xor1_out), .b(cin), .y(sum), .vdd(vdd), .vss(vss));
    
    // cout = ab + (a⊕b)cin
    occam_cmos_and2 and1 (.a(a), .b(b), .y(and1_out), .vdd(vdd), .vss(vss));
    occam_cmos_and2 and2 (.a(xor1_out), .b(cin), .y(and2_out), .vdd(vdd), .vss(vss));
    occam_cmos_or2 or1 (.a(and1_out), .b(and2_out), .y(cout), .vdd(vdd), .vss(vss));
    
endmodule

module occam_cmos_cpu_slice (
    input wire clk,
    input wire reset,
    input wire [7:0] data_in,
    output reg [7:0] data_out,
    input wire vdd,
    input wire vss
);
    // 8位CMOS CPU切片 - 极简处理单元
    
    reg [7:0] reg_a, reg_b;
    wire [7:0] alu_out;
    wire [7:0] carry;
    
    // 8位加法器
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : adder_slice
            if (i == 0) begin
                occam_cmos_adder add_i (
                    .a(reg_a[i]), .b(reg_b[i]), .cin(1'b0),
                    .sum(alu_out[i]), .cout(carry[i]),
                    .vdd(vdd), .vss(vss)
                );
            end else begin
                occam_cmos_adder add_i (
                    .a(reg_a[i]), .b(reg_b[i]), .cin(carry[i-1]),
                    .sum(alu_out[i]), .cout(carry[i]),
                    .vdd(vdd), .vss(vss)
                );
            end
        end
    endgenerate
    
    // 寄存器更新
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            reg_a <= 8'h00;
            reg_b <= 8'h00;
            data_out <= 8'h00;
        end else begin
            reg_b <= reg_a;      // 移位
            reg_a <= data_in;    // 新数据
            data_out <= alu_out; // ALU输出
        end
    end
    
endmodule

// 测试平台
module occam_cmos_testbench;

reg clk, reset;
reg vdd, vss;
reg [7:0] data_in;
wire [7:0] data_out;

// 实例化CPU切片
occam_cmos_cpu_slice dut (
    .clk(clk),
    .reset(reset),
    .data_in(data_in),
    .data_out(data_out),
    .vdd(vdd),
    .vss(vss)
);

// 时钟生成
initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// 电源
initial begin
    vdd = 1'b1;  // 3.3V
    vss = 1'b0;  // 0V
end

// 测试序列
initial begin
    $display("=== 奥卡姆CMOS电路测试 ===");
    
    // 复位
    reset = 1;
    data_in = 8'h00;
    #20 reset = 0;
    
    // 测试加法: 5 + 3 = 8
    $display("测试: 5 + 3");
    data_in = 8'h05;  // 输入5
    #10;
    data_in = 8'h03;  // 输入3
    #10;
    
    $display("结果: %d", data_out);
    
    // 测试: 15 + 7 = 22
    $display("测试: 15 + 7");
    data_in = 8'h0F;  // 输入15
    #10;
    data_in = 8'h07;  // 输入7
    #10;
    
    $display("结果: %d", data_out);
    
    #50;
    $display("=== CMOS测试完成 ===");
    $finish;
end

// 波形监控
initial begin
    $dumpfile("occam_cmos.vcd");
    $dumpvars(0, occam_cmos_testbench);
end

endmodule
