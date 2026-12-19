`timescale 1ns/1ps

module array_mult #(
    parameter WIDTH = 4  
)(
    input  logic [WIDTH-1:0]   a,
    input  logic [WIDTH-1:0]   b,
    output logic [2*WIDTH-1:0] out
);
    logic [WIDTH*WIDTH-1:0] partial_prod;
    logic [WIDTH-1:0] sum_row   [WIDTH-2:0];
    logic             carry_row [WIDTH-2:0];

    partial_mult #(.WIDTH(WIDTH)) partial_mult0 (
        .a   (a),
        .b   (b),
        .out (partial_prod)
    );

    assign out[0] = partial_prod[0];

    genvar i;
    generate
        for (i = 0; i < WIDTH-1; i++) begin : gen_rows
            if (i == 0) begin : gen_first_row
                part_adder #(.WIDTH(WIDTH)) u_part_adder (
                    .a     ({1'b0, partial_prod[WIDTH-1 : 1]}),
                    .b     (partial_prod[2*WIDTH-1 : WIDTH]),
                    .sum   (sum_row[0]),
                    .c_out (carry_row[0])
                );
            end 
            else begin : gen_next_rows
                part_adder #(.WIDTH(WIDTH)) u_part_adder (
                    .a     ({carry_row[i-1], sum_row[i-1][WIDTH-1 : 1]}),
                    .b     (partial_prod[(i+2)*WIDTH-1 : (i+1)*WIDTH]),
                    .sum   (sum_row[i]),
                    .c_out (carry_row[i])
                );
            end

            assign out[i+1] = sum_row[i][0];
        end
    endgenerate

    assign out[2*WIDTH-1 : WIDTH] = {carry_row[WIDTH-2], sum_row[WIDTH-2][WIDTH-1 : 1]};
endmodule

/* verilator lint_off DECLFILENAME */
module part_adder #(
/* verilator lint_on DECLFILENAME */
    parameter WIDTH = 4
) (
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    output logic [WIDTH-1:0] sum,
    output logic             c_out
    
);
    logic [WIDTH-1:0] carry;

    half_adder u_ha (
        .a     (a[0]),
        .b     (b[0]),
        .sum   (sum[0]),
        .c_out (carry[0])
    );

    genvar j;
    generate
        for (j = 1; j < WIDTH; j++) begin : gen_fa
            full_adder u_fa (
                .a     (a[j]),
                .b     (b[j]),
                .c_in  (carry[j-1]),
                .sum   (sum[j]),
                .c_out (carry[j])
            );
        end
    endgenerate

    assign c_out = carry[WIDTH-1];
endmodule
