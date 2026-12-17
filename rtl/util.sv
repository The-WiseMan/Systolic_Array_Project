`timescale 1ns/1ps

/* verilator lint_off MULTITOP */
/* verilator lint_off DECLFILENAME */
module partial_mult #(
/* verilator lint_on DECLFILENAME */
/* verilator lint_on MULTITOP */
    parameter int unsigned WIDTH = 4
)
(
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    output logic [WIDTH*WIDTH-1:0] out
);
    always_comb begin
        for (int i = 0; i < WIDTH; i++) begin
            out[i*WIDTH +: WIDTH] = a & {WIDTH{b[i]}};
        end
    end
endmodule


/* verilator lint_off MULTITOP */
module full_adder (
/* verilator lint_on MULTITOP */
    input  logic a,
    input  logic b,
    input  logic c_in,
    output logic sum,
    output logic c_out
);
    assign sum = a ^ b ^ c_in;
    assign c_out = (a & b) | (b & c_in) | (a & c_in);
endmodule


/* verilator lint_off MULTITOP */
module half_adder (
/* verilator lint_on MULTITOP */
    input  logic a,
    input  logic b,
    output logic sum,
    output logic c_out
);
    assign sum = a ^ b;
    assign c_out = a & b;
endmodule
