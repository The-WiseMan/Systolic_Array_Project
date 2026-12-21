`timescale 1ns/1ps

module tb_gls_array_mult;
    localparam int unsigned WIDTH     = 4;
    localparam int unsigned NUM_RAND  = 10000;
    localparam logic [WIDTH-1:0] MAX_VAL  = {WIDTH{1'b1}};
    localparam logic [WIDTH-1:0] ZERO_VAL = {WIDTH{1'b0}};
    localparam logic [WIDTH-1:0] ONE_VAL  = WIDTH'(1);

    // ---------------------------------------------------------
    // DUT Signals
    // ---------------------------------------------------------

    // dut1: array_mult signals
    logic [WIDTH-1:0]   am_a;
    logic [WIDTH-1:0]   am_b;
    logic [2*WIDTH-1:0] am_out;

    // Test counters
    int unsigned am_tests  = 0;
    int unsigned am_errors = 0;

    // ---------------------------------------------------------
    // VCD Waveform Dump
    // ---------------------------------------------------------
    initial begin
        $dumpfile("tb_array_mult.vcd");
        $dumpvars(0, tb_array_mult);
    end

    // ---------------------------------------------------------
    // DUT Instantiations
    // ---------------------------------------------------------
    array_mult dut1 (
        .a   (am_a),
        .b   (am_b),
        .out (am_out)
    );

    // ---------------------------------------------------------
    // Helper Functions & Checking Tasks
    // ---------------------------------------------------------
    // Generates a WIDTH-bit random vector for any WIDTH
    function automatic logic [WIDTH-1:0] rand_vec();
        logic [WIDTH-1:0] val;
        /* verilator lint_off UNUSEDSIGNAL */
        int unsigned      r;
        /* verilator lint_on UNUSEDSIGNAL */
        val = '0;
        for (int i = 0; i < WIDTH; i += 32) begin
            r    = $urandom();
            val |= (WIDTH'(r) << i);
        end
        return val;
    endfunction

    // Check array_mult: unsigned multiplication => out == a * b
    task automatic check_array_mult(
        input logic [WIDTH-1:0] in_a,
        input logic [WIDTH-1:0] in_b
    );
        logic [2*WIDTH-1:0] expected;

        am_a = in_a;
        am_b = in_b;
        #5;

        expected = {{WIDTH{1'b0}}, in_a} * {{WIDTH{1'b0}}, in_b};
        am_tests++;

        if (am_out !== expected) begin
            am_errors++;
            $error("[array_mult FAIL] a=%0d (0x%0h), b=%0d (0x%0h) | Got: 0x%0h (%0d) | Exp: 0x%0h (%0d)",
                   in_a, in_a, in_b, in_b,
                   am_out, am_out,
                   expected, expected);
        end
    endtask

    // ---------------------------------------------------------
    // Main Test Sequence
    // ---------------------------------------------------------
    initial begin
        logic [WIDTH-1:0] alt_a, alt_b;

        // Initialize inputs
        am_a = ZERO_VAL;
        am_b = ZERO_VAL;
        #5;

        // Build alternating bit patterns (e.g., 0xAA / 0x55 for WIDTH=8)
        for (int i = 0; i < WIDTH; i++) begin
            alt_a[i] = i[0];
            alt_b[i] = ~i[0];
        end

        $display("==================================================");
        $display(" Starting Testbench (WIDTH = %0d)", WIDTH);
        $display("==================================================");

        // 1. Directed corner cases (carry propagation, overflow, boundaries)
        $display("[%0t] Running directed corner cases...", $time);
        
        // array_mult
        check_array_mult(ZERO_VAL, ZERO_VAL);
        check_array_mult(ZERO_VAL, MAX_VAL);
        check_array_mult(MAX_VAL,  ZERO_VAL);
        check_array_mult(ONE_VAL,  ONE_VAL);
        check_array_mult(MAX_VAL,  ONE_VAL);
        check_array_mult(ONE_VAL,  MAX_VAL);
        check_array_mult(MAX_VAL,  MAX_VAL);   // Maximum 2*WIDTH product
        check_array_mult(alt_a,    alt_b);
        check_array_mult(alt_a,    alt_a);

        // 2. Walking-1s (verifies every bit lane of HA/FA and partial products)
        $display("[%0t] Running walking-1s tests...", $time);
        for (int i = 0; i < WIDTH; i++) begin
            for (int j = 0; j < WIDTH; j++) begin
                check_array_mult(ONE_VAL << i, ONE_VAL << j);
            end
        end

        // 3. Exhaustive sweep for WIDTH <= 8, randomized for wider widths
        if (WIDTH <= 8) begin
            $display("[%0t] Running exhaustive sweep (%0d vectors per DUT)...",
                     $time, (1 << WIDTH) * (1 << WIDTH));
            for (int i = 0; i < (1 << WIDTH); i++) begin
                for (int j = 0; j < (1 << WIDTH); j++) begin
                    check_array_mult(i[WIDTH-1:0], j[WIDTH-1:0]);
                end
            end
        end else begin
            $display("[%0t] Running %0d random vectors per DUT...", $time, NUM_RAND);
            for (int i = 0; i < NUM_RAND; i++) begin
                check_array_mult(rand_vec(), rand_vec());
            end
        end

        // 4. Final Report
        $display("==================================================");
        $display(" array_mult : %0d tests run, %0d errors", am_tests, am_errors);
        if (am_errors == 0) begin
            $display(" OVERALL RESULT: PASS");
        end else begin
            $display(" OVERALL RESULT: FAIL");
        end
        $display("==================================================");
        $finish;
    end

endmodule
