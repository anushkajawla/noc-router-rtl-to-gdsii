
`timescale 1ns/1ps

module tb_switch_allocator;

    localparam NUM_PORTS = 5;
    localparam NUM_VCS   = 2;
    localparam NUM_REQ   = NUM_PORTS * NUM_VCS;

    logic clk;
    logic rst_n;

    logic [NUM_REQ-1:0] vc_req;
    logic [2:0] vc_out [NUM_REQ-1:0];
    logic [NUM_PORTS-1:0] out_ready;

    logic [NUM_REQ-1:0] vc_grant;
  logic [NUM_REQ-1:0][2:0] grant_out;
    logic [NUM_REQ-1:0] expected_grant;

    integer tests;
    integer errors;
    integer k;
    integer grant_count;

    // DUT: Device Under Test
    switch_allocator #(
        .NUM_PORTS(NUM_PORTS),
        .NUM_VCS(NUM_VCS)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .vc_req(vc_req),
        .vc_out(vc_out),
        .out_ready(out_ready),
        .vc_grant(vc_grant),
        .grant_out(grant_out)
    );

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    // Verify that each physical input and output gets at most one grant.
    task automatic check_grant_constraints;
        integer i, v, o, count;
        begin
            for (i = 0; i < NUM_PORTS; i = i + 1) begin
                count = 0;
                for (v = 0; v < NUM_VCS; v = v + 1)
                    if (vc_grant[i*NUM_VCS + v])
                        count = count + 1;

                if (count > 1) begin
                    $display("FAIL: Input %0d received %0d grants", i, count);
                    errors = errors + 1;
                end
            end

            for (o = 0; o < NUM_PORTS; o = o + 1) begin
                count = 0;
                for (i = 0; i < NUM_REQ; i = i + 1)
                    if (vc_grant[i] && (grant_out[i] === o))
                        count = count + 1;

                if (count > 1) begin
                    $display("FAIL: Output %0d issued %0d grants", o, count);
                    errors = errors + 1;
                end
            end
        end
    endtask

    initial begin

        clk = 0;
        rst_n = 0;
        vc_req = '0;
        out_ready = '0;
        expected_grant = '0;

        tests = 0;
        errors = 0;

        for (k = 0; k < NUM_REQ; k = k + 1)
            vc_out[k] = '0;

        // Apply reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Test 1: Idle condition
        out_ready = '1;
        vc_req = '0;
        #1;

        tests = tests + 1;

        if (vc_grant === '0) begin
            $display("PASS: Idle condition");
        end
        else begin
            $display("FAIL: Idle condition");
            errors = errors + 1;
        end

        // Test 2: Independent requests
        // Input 0, VC0 -> Output 0
        // Input 1, VC0 -> Output 1
        // Input 2, VC1 -> Output 2

        vc_req = '0;

        vc_req[0] = 1'b1;
        vc_req[2] = 1'b1;
        vc_req[5] = 1'b1;

        vc_out[0] = 0;
        vc_out[2] = 1;
        vc_out[5] = 2;

        expected_grant = '0;
        expected_grant[0] = 1'b1;
        expected_grant[2] = 1'b1;
        expected_grant[5] = 1'b1;

        #1;

        tests = tests + 1;

        if (vc_grant === expected_grant &&
            grant_out[0] === 3'd0 &&
            grant_out[2] === 3'd1 &&
            grant_out[5] === 3'd2) begin

            $display("PASS: Independent requests");

        end
        else begin

            $display("FAIL: Independent requests");
            $display("Expected grant = %b", expected_grant);
            $display("Actual grant   = %b", vc_grant);

            $display("grant_out[0] = %b", grant_out[0]);
            $display("grant_out[2] = %b", grant_out[2]);
            $display("grant_out[5] = %b", grant_out[5]);

            errors = errors + 1;

        end

        // Test 3: Three inputs contend for the same output.
        vc_req = '0;
        out_ready = '1;
        vc_req[0] = 1'b1;
        vc_req[2] = 1'b1;
        vc_req[4] = 1'b1;
        vc_out[0] = 3;
        vc_out[2] = 3;
        vc_out[4] = 3;
        #1;

        grant_count = 0;
        for (k = 0; k < NUM_REQ; k = k + 1)
            if (vc_grant[k]) grant_count = grant_count + 1;

        tests = tests + 1;
        if (grant_count == 1)
            $display("PASS: Output contention - exactly one winner");
        else begin
            $display("FAIL: Output contention - expected 1 grant, got %0d", grant_count);
            errors = errors + 1;
        end
        check_grant_constraints();

        // Test 4: Both VCs of one physical input request different outputs.
        vc_req = '0;
        vc_req[0] = 1'b1;
        vc_req[1] = 1'b1;
        vc_out[0] = 0;
        vc_out[1] = 1;
        #1;

        grant_count = 0;
        for (k = 0; k < NUM_REQ; k = k + 1)
            if (vc_grant[k]) grant_count = grant_count + 1;

        tests = tests + 1;
        if (grant_count == 1)
            $display("PASS: Input VC conflict - exactly one winner");
        else begin
            $display("FAIL: Input VC conflict - expected 1 grant, got %0d", grant_count);
            errors = errors + 1;
        end
        check_grant_constraints();

        // Reset arbitration pointers before fairness testing.
        @(negedge clk);
        rst_n = 0;
        vc_req = '0;
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Test 5: Round-robin fairness under sustained contention.
        vc_req = '0;
        out_ready = '1;
        vc_req[0] = 1'b1;
        vc_req[2] = 1'b1;
        vc_req[4] = 1'b1;
        vc_out[0] = 3;
        vc_out[2] = 3;
        vc_out[4] = 3;

        for (k = 0; k < 6; k = k + 1) begin
            case (k % 3)
                0: expected_grant = 10'b0000000001;
                1: expected_grant = 10'b0000000100;
                2: expected_grant = 10'b0000010000;
            endcase

            #1;
            tests = tests + 1;

            if (vc_grant === expected_grant)
                $display("PASS: Fairness cycle %0d - winner requester %0d",
                         k, (k % 3) * 2);
            else begin
                $display("FAIL: Fairness cycle %0d", k);
                $display("Expected = %b, Actual = %b",
                         expected_grant, vc_grant);
                errors = errors + 1;
            end

            check_grant_constraints();
            @(posedge clk);
            #1;
        end

        // Test 6: Backpressure must not issue a grant or advance priority.
        vc_req = '0;
        vc_req[0] = 1'b1;
        vc_req[2] = 1'b1;
        vc_req[4] = 1'b1;
        out_ready = '0;
        #1;

        tests = tests + 1;
        if (vc_grant === '0)
            $display("PASS: Backpressure - no grant while output is blocked");
        else begin
            $display("FAIL: Backpressure - grant issued while blocked");
            errors = errors + 1;
        end

        // Hold requests through a clock edge while output remains blocked.
        @(posedge clk);
        #1;
        @(negedge clk);
        out_ready[3] = 1'b1;
        #1;

        tests = tests + 1;
        if (vc_grant === 10'b0000000001)
            $display("PASS: Backpressure - arbitration priority preserved");
        else begin
            $display("FAIL: Backpressure - arbitration priority changed");
            $display("Expected = 0000000001, Actual = %b", vc_grant);
            errors = errors + 1;
        end

        check_grant_constraints();

        // Test 7: Both VCs of one input must alternate under sustained requests.
        // Reset pointers so VC0 has the initial priority.
        @(negedge clk);
        rst_n = 0;
        vc_req = '0;
        out_ready = '0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        vc_req = '0;
        vc_req[0] = 1'b1; // Input 0, VC0
        vc_req[1] = 1'b1; // Input 0, VC1
        vc_out[0] = 3;
        vc_out[1] = 3;
        out_ready = '1;

        for (k = 0; k < 6; k = k + 1) begin
            expected_grant = (k % 2 == 0)
                           ? 10'b0000000001
                           : 10'b0000000010;

            #1;
            tests = tests + 1;

            if (vc_grant === expected_grant)
                $display("PASS: VC fairness cycle %0d - VC%0d wins",
                         k, k % 2);
            else begin
                $display("FAIL: VC fairness cycle %0d", k);
                $display("Expected = %b, Actual = %b",
                         expected_grant, vc_grant);
                errors = errors + 1;
            end

            check_grant_constraints();
            @(posedge clk);
            #1;
        end

        $display("-----------------------------");
        $display("Tests: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("INITIAL TESTS PASS");
        else
            $display("INITIAL TESTS FAIL");

        $finish;
    end

endmodule
