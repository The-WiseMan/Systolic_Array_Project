/* This testbench tests half adder, full adder and partial multiplier.
 * The partial multiplier is parameterized with WIDTH and takes 2 inputs of defined width 
 * and output a vector of width WIDTH*WIDTH where each partial product is concatinated together
 * with LSB being partial product with b[0] */

`timescale 1ns/1ps

module tb_util;

    localparam int unsigned WIDTH = 8;

    int error_count = 0;

    // -------------------------------------------------------------------------
    // DUT 1: half_adder signals & instantiation
    // -------------------------------------------------------------------------
    logic ha_a, ha_b;
    logic ha_sum, ha_cout;

    half_adder dut_ha (
        .a     (ha_a),
        .b     (ha_b),
        .sum   (ha_sum),
        .c_out (ha_cout)
    );

    // -------------------------------------------------------------------------
    // DUT 2: full_adder signals & instantiation
    // -------------------------------------------------------------------------
    logic fa_a, fa_b, fa_cin;
    logic fa_sum, fa_cout;

    full_adder dut_fa (
        .a     (fa_a),
        .b     (fa_b),
        .c_in  (fa_cin),
        .sum   (fa_sum),
        .c_out (fa_cout)
    );

    // -------------------------------------------------------------------------
    // DUT 3: partial_mult signals & instantiation
    // -------------------------------------------------------------------------
    logic [WIDTH-1:0]       pm_a;
    logic [WIDTH-1:0]       pm_b;
    logic [WIDTH*WIDTH-1:0] pm_out;

    partial_mult #(
        .WIDTH (WIDTH)
    ) dut_pm (
        .a   (pm_a),
        .b   (pm_b),
        .out (pm_out)
    );

    // -------------------------------------------------------------------------
    // Waveform Dump
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("tb_util.vcd");
        $dumpvars(0, tb_util);
    end

    // -------------------------------------------------------------------------
    // Verification Tasks
    // -------------------------------------------------------------------------
    task automatic check_half_adder(input logic a, input logic b);
        logic [1:0] expected;
        ha_a = a;
        ha_b = b;
        #1ns;
        expected = a + b;
        assert ({ha_cout, ha_sum} === expected)
            else begin
                $error("[half_adder] a=%b b=%b | got {cout,sum}=%b, exp=%b",
                       a, b, {ha_cout, ha_sum}, expected);
                error_count++;
            end
    endtask

    task automatic check_full_adder(input logic a, input logic b, input logic cin);
        logic [1:0] expected;
        fa_a   = a;
        fa_b   = b;
        fa_cin = cin;
        #1ns;
        expected = a + b + cin;
        assert ({fa_cout, fa_sum} === expected)
            else begin
                $error("[full_adder] a=%b b=%b cin=%b | got {cout,sum}=%b, exp=%b",
                       a, b, cin, {fa_cout, fa_sum}, expected);
                error_count++;
            end
    endtask

    task automatic check_partial_mult(input logic [WIDTH-1:0] a, input logic [WIDTH-1:0] b);
        logic [WIDTH*WIDTH-1:0] expected;
        pm_a = a;
        pm_b = b;
        #1ns;

        expected = '0;
        for (int i = 0; i < WIDTH; i++) begin
            expected[i*WIDTH +: WIDTH] = b[i] ? a : '0;
        end
        
        assert (pm_out === expected)
            else begin
                $error("[partial_mult] a=0x%0h b=%b | got=0x%0h, exp=0x%0h",
                       a, b, pm_out, expected);
                error_count++;
            end
    endtask

    // -------------------------------------------------------------------------
    // Main Test Sequence
    // -------------------------------------------------------------------------
    initial begin
        // Initialize all inputs cleanly at t = 0
        {ha_a, ha_b}         = '0;
        {fa_a, fa_b, fa_cin} = '0;
        pm_a                 = '0;
        pm_b                 = '0;
        #5ns;

        // 1. Exhaustive test for half_adder (all 4 combinations)
        for (int i = 0; i < 4; i++) begin
            check_half_adder(i[1], i[0]);
        end

        // 2. Exhaustive test for full_adder (all 8 combinations)
        for (int i = 0; i < 8; i++) begin
            check_full_adder(i[2], i[1], i[0]);
        end

        // 3. Directed corner cases + randomized tests for partial_mult
        check_partial_mult('0, '0);
        check_partial_mult('0, '1);
        check_partial_mult('1, '0); // '1 fills all WIDTH bits with 1s
        check_partial_mult('1, '1);

        // Walking-1s on b to verify each partial-product slice independently
        for (int i = 0; i < WIDTH; i++) begin
            check_partial_mult('1, WIDTH'(1) << i);
        end

        repeat (20) begin
            check_partial_mult(WIDTH'($urandom()), WIDTH'($urandom()));
        end

        // Final Summary
        if (error_count == 0)
            $display("PASS: tb_util completed with 0 errors.");
        else
            $display("FAIL: tb_util completed with %0d error(s).", error_count);

        $finish;
    end

endmodule
