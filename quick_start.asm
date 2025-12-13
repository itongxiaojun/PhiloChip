; 奥卡姆FPGA快速上手示例
; 功能：计算 3 + 5 = 8

START:
    LOAD  num1     ; 加载第一个数 (3)
    ADD   num2     ; 加上第二个数 (5)  
    STORE result   ; 保存结果 (8)
    HALT           ; 停止执行

; 数据区 (地址16开始)
num1:   .byte 3    ; 第一个数
num2:   .byte 5    ; 第二个数  
result: .byte 0    ; 结果存储
