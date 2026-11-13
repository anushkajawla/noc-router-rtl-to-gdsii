`timescale 1ns/1ps

module tb_noc_router;

    localparam DATA_WIDTH = 32;
    localparam NUM_PORTS  = 5;

    logic clk;
    logic rst_n;

    logic [1:0] current_x, current_y;

    logic [NUM_PORTS-1:0] in_valid;
    logic [NUM_PORTS-1:0] in_vc;
    logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] in_data;
    logic [NUM_PORTS-1:0] in_ready;

    logic [NUM_PORTS-1:0] out_ready;
    logic [NUM_PORTS-1:0] out_valid;
    logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data;

    integer tests;
    integer errors;

    // Router under test
    noc_router dut (
        .clk(clk),
        .rst_n(rst_n),
        .current_x(current_x),
        .current_y(current_y),
        .in_valid(in_valid),
        .in_vc(in_vc),
        .in_data(in_data),
        .in_ready(in_ready),
        .out_ready(out_ready),
        .out_valid(out_valid),
        .out_data(out_data)
    );

    // 10 ns clock period
    initial clk = 0;
    always #5 clk = ~clk;

    // Check one output
    task check_output;
        input integer port;
        input expected_valid;
        input [DATA_WIDTH-1:0] expected_data;
        input [8*40-1:0] test_name;
        begin
            tests = tests + 1;

            if (out_valid[port] !== expected_valid) begin
                $display("FAIL: %0s - output %0d valid mismatch",
                         test_name, port);
                errors = errors + 1;
            end
            else if (expected_valid &&
                     out_data[port] !== expected_data) begin
                $display("FAIL: %0s - output %0d data mismatch",
                         test_name, port);
                $display("  Expected: %h", expected_data);
                $display("  Actual:   %h", out_data[port]);
                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s - output %0d",
                         test_name, port);
            end
        end
    endtask

    initial begin
        tests = 0;
        errors = 0;

        rst_n = 0;
        current_x = 2'd1;
        current_y = 2'd1;

        in_valid = '0;
        in_vc = '0;
        in_data = '0;
        out_ready = '1;

        // Reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // ============================================
        // TEST 1: Single flit from Local input to East
        // ============================================

        $display("\nTEST 1: Local input -> East output");

        @(negedge clk);
        in_valid[4] = 1'b1;
        in_vc[4] = 1'b0;
        in_data[4] = {2'd2, 2'd1, 2'b11, 26'h12345};

        @(posedge clk);
        #1;

        in_valid[4] = 1'b0;

        // Current router (1,1), destination (2,1).
        // XY routing must select East (output 2).
        check_output(
            2,
            1'b1,
            {2'd2, 2'd1, 2'b11, 26'h12345},
            "Local to East"
        );

        check_output(0, 1'b0, '0, "Other output idle");
        check_output(1, 1'b0, '0, "Other output idle");
        check_output(3, 1'b0, '0, "Other output idle");
        check_output(4, 1'b0, '0, "Other output idle");

        // Allow the granted flit to leave the input buffer.
        @(posedge clk);
        #1;

        // ============================================
        // TEST 2: Two independent simultaneous transfers
        // ============================================

        $display("\nTEST 2: Two simultaneous independent transfers");

        @(negedge clk);

        // Input 0 -> North (destination 1,0)
        in_valid[0] = 1'b1;
        in_vc[0] = 1'b0;
        in_data[0] = {2'd1, 2'd0, 2'b11, 26'h11111};

        // Input 1, VC1 -> South (destination 1,2)
        in_valid[1] = 1'b1;
        in_vc[1] = 1'b1;
        in_data[1] = {2'd1, 2'd2, 2'b11, 26'h22222};

        @(posedge clk);
        #1;

        in_valid[0] = 1'b0;
        in_valid[1] = 1'b0;

        // Both outputs should be valid simultaneously.
        check_output(
            0, 1'b1,
            {2'd1, 2'd0, 2'b11, 26'h11111},
            "Input 0 to North"
        );

        check_output(
            1, 1'b1,
            {2'd1, 2'd2, 2'b11, 26'h22222},
            "Input 1 VC1 to South"
        );

        check_output(2, 1'b0, '0, "Unused output");
        check_output(3, 1'b0, '0, "Unused output");
        check_output(4, 1'b0, '0, "Unused output");

        @(posedge clk);
        #1;

        // ============================================
        // TEST 3: Two inputs contend for the same output
        // ============================================

        $display("\nTEST 3: Two inputs contend for East output");

        @(negedge clk);

        // Both inputs request East (destination 2,1).
        in_valid[0] = 1'b1;
        in_vc[0] = 1'b0;
        in_data[0] = {2'd2, 2'd1, 2'b11, 26'hAAAAA};

        in_valid[1] = 1'b1;
        in_vc[1] = 1'b0;
        in_data[1] = {2'd2, 2'd1, 2'b11, 26'hBBBBB};

        @(posedge clk);
        #1;

        in_valid[0] = 1'b0;
        in_valid[1] = 1'b0;

        // Exactly one contender must win.
        tests = tests + 1;
        if (out_valid[2] !== 1'b1) begin
            $display("FAIL: Contention - East output not valid");
            errors = errors + 1;
        end
        else if ((out_data[2] !== {2'd2, 2'd1, 2'b11, 26'hAAAAA}) &&
                 (out_data[2] !== {2'd2, 2'd1, 2'b11, 26'hBBBBB})) begin
            $display("FAIL: Contention - unexpected winner data");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Contention - exactly one valid winner");
        end

        // The losing flit must remain buffered and get the
        // next opportunity to use East.
        @(posedge clk);
        #1;

        tests = tests + 1;
        if (out_valid[2] !== 1'b1) begin
            $display("FAIL: Contention - waiting flit was lost");
            errors = errors + 1;
        end
        else if ((out_data[2] === {2'd2, 2'd1, 2'b11, 26'hAAAAA}) ||
                 (out_data[2] === {2'd2, 2'd1, 2'b11, 26'hBBBBB})) begin
            $display("PASS: Contention - waiting flit transferred");
        end
        else begin
            $display("FAIL: Contention - unexpected waiting flit");
            errors = errors + 1;
        end

        @(posedge clk);
        #1;
        check_output(2, 1'b0, '0, "Contention buffers drained");

        // ============================================
        // TEST 4: Output backpressure
        // ============================================

        $display("\nTEST 4: East output backpressure");

        @(negedge clk);
        out_ready[2] = 1'b0;

        in_valid[3] = 1'b1;
        in_vc[3] = 1'b0;
        in_data[3] = {2'd2, 2'd1, 2'b11, 26'hCCCCC};

        @(posedge clk);
        #1;
        in_valid[3] = 1'b0;

        // East is not ready, so no transfer should occur.
        check_output(2, 1'b0, '0, "Backpressure blocks transfer");

        // Release backpressure.
        @(negedge clk);
        out_ready[2] = 1'b1;
        #1;

        check_output(
            2, 1'b1,
            {2'd2, 2'd1, 2'b11, 26'hCCCCC},
            "Backpressure released"
        );

        // Transfer the waiting flit.
        @(posedge clk);
        #1;

        check_output(2, 1'b0, '0, "Backpressure buffer drained");

        // ============================================
        // Final result
        // ============================================

        $display("\n====================================");
        $display("NoC ROUTER INTEGRATION TEST SUMMARY");
        $display("Total checks : %0d", tests);
        $display("Errors       : %0d", errors);
        $display("====================================");

        if (errors == 0)
            $display("========== ROUTER TEST PASS ==========");
        else
            $display("========== ROUTER TEST FAIL ==========");

        $finish;
    end

endmodule
