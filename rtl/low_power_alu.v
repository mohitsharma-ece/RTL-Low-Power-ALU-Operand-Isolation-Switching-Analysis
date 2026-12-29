`timescale 1ns/1ps
// MODE: 0 = baseline, 1 = global isolation, 2 = per-unit AND isolation,
//       3 = per-unit latch isolation
module low_power_alu #(
    parameter WIDTH = 8,
    parameter MODE  = 2
)(
    input  wire             enable,
    input  wire [2:0]       opcode,
    input  wire [WIDTH-1:0] a, b,
    output reg  [WIDTH-1:0] result,
    output reg              carry,   // ADD: carry out, SUB: 1 = no borrow
    output wire             zero     // valid only when enable = 1
);
    // Unit decode
    wire op_ar = (opcode[2:1] == 2'b00);   // 000, 001
    wire op_sh = (opcode[2:1] == 2'b11);   // 110, 111
    wire op_lg = !op_ar && !op_sh;         // 010 to 101

    wire sel_ar = (MODE == 0) ? 1'b1 : (MODE == 1) ? enable : enable & op_ar;
    wire sel_lg = (MODE == 0) ? 1'b1 : (MODE == 1) ? enable : enable & op_lg;
    wire sel_sh = (MODE == 0) ? 1'b1 : (MODE == 1) ? enable : enable & op_sh;

    // Operand isolation
    wire [WIDTH-1:0] ar_a, ar_b, lg_a, lg_b, sh_a;

    generate if (MODE == 3) begin : g_latch    // hold previous operands
        reg [WIDTH-1:0] q_ar_a, q_ar_b, q_lg_a, q_lg_b, q_sh_a;
        always @(*) if (sel_ar) begin q_ar_a = a; q_ar_b = b; end
        always @(*) if (sel_lg) begin q_lg_a = a; q_lg_b = b; end
        always @(*) if (sel_sh) q_sh_a = a;
        assign ar_a = q_ar_a, ar_b = q_ar_b;
        assign lg_a = q_lg_a, lg_b = q_lg_b;
        assign sh_a = q_sh_a;
    end else begin : g_and                     // force zeros
        assign ar_a = a & {WIDTH{sel_ar}}, ar_b = b & {WIDTH{sel_ar}};
        assign lg_a = a & {WIDTH{sel_lg}}, lg_b = b & {WIDTH{sel_lg}};
        assign sh_a = a & {WIDTH{sel_sh}};
    end endgenerate

    // Functional units
    wire [WIDTH:0] ar_y = opcode[0] ? {(ar_a >= ar_b), ar_a - ar_b}
                                    : {1'b0, ar_a} + {1'b0, ar_b};
    reg  [WIDTH-1:0] lg_y;
    wire [WIDTH-1:0] sh_y = opcode[0] ? (sh_a >> 1) : (sh_a << 1);

    always @(*) begin
        case (opcode)
            3'b010:  lg_y = lg_a & lg_b;
            3'b011:  lg_y = lg_a | lg_b;
            3'b100:  lg_y = lg_a ^ lg_b;
            3'b101:  lg_y = ~lg_a;
            default: lg_y = {WIDTH{1'b0}};
        endcase
    end

    // Output multiplexer
    always @(*) begin
        result = {WIDTH{1'b0}};
        carry  = 1'b0;
        if (enable) begin
            if (op_ar) begin
                result = ar_y[WIDTH-1:0];
                carry  = ar_y[WIDTH];
            end else if (op_sh)
                result = sh_y;
            else
                result = lg_y;
        end
    end

    assign zero = enable && (result == {WIDTH{1'b0}});
endmodule