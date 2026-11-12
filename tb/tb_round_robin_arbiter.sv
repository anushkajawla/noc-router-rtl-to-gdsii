`timescale 1ns/1ps

module tb_round_robin_arbiter;

    reg clk;
    reg rst_n;
    reg [4:0] req;
    reg grant_ready;

    wire [4:0] grant;
    wire grant_valid;
    wire [2:0] grant_idx;

    integer tests;
    integer errors;
    integer i;

    round_robin_arbiter #(
        .NUM_REQ(5)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .req(req),
        .grant_ready(grant_ready),
        .grant(grant),
        .grant_valid(grant_valid),
        .grant_idx(grant_idx)
    );

    // 10 ns clock period
    always #5 clk = ~clk;

    // Check the arbiter's combinational output
    task check_grant;
        input [4:0] req_value;
        input ready_value;
        input expected_valid;
        input [4:0] expected_grant;
        input [2:0] expected_idx;

        begin
            req = req_value;
            grant_ready = ready_value;
            #1;

            tests = tests + 1;

            if (grant_valid !== expected_valid ||
                grant !== expected_grant ||
                grant_idx !== expected_idx) begin

                errors = errors + 1;

                $display("FAIL: req=%b ready=%b", req_value, ready_value);
                $display("Expected: valid=%b grant=%b idx=%d",
                         expected_valid, expected_grant, expected_idx);
                $display("Actual:   valid=%b grant=%b idx=%d",
                         grant_valid, grant, grant_idx);
            end
            else begin
                $display("PASS: req=%b grant=%b idx=%d",
                         req_value, grant, grant_idx);
            end
        end
    endtask

    // Wait for an active clock edge so an accepted grant
    // can update the round-robin pointer.
    task accept_grant;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;
        req = 0;
        grant_ready = 0;
        tests = 0;
        errors = 0;

        // Reset the arbiter
        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        // TEST 1: No requests
        check_grant(5'b00000, 1'b1, 1'b0, 5'b00000, 3'd0);

        // TEST 2: Only requester 2 is active
        check_grant(5'b00100, 1'b1, 1'b1, 5'b00100, 3'd2);
        accept_grant();

        // TEST 3: All requesters continuously active.
        // Pointer should currently start at requester 3.
        check_grant(5'b11111, 1'b1, 1'b1, 5'b01000, 3'd3);
        accept_grant();

        check_grant(5'b11111, 1'b1, 1'b1, 5'b10000, 3'd4);
        accept_grant();

        check_grant(5'b11111, 1'b1, 1'b1, 5'b00001, 3'd0);
        accept_grant();

        check_grant(5'b11111, 1'b1, 1'b1, 5'b00010, 3'd1);
        accept_grant();

        check_grant(5'b11111, 1'b1, 1'b1, 5'b00100, 3'd2);
        accept_grant();

        // TEST 4: Stall the grant.
        // Pointer should now start at requester 3.
        // With grant_ready=0, it must remain there.
        for (i = 0; i < 3; i = i + 1) begin
            check_grant(5'b11111, 1'b0, 1'b1, 5'b01000, 3'd3);
            accept_grant();
        end

        // TEST 5: Accept the stalled grant.
        // Pointer should advance to requester 4.
        check_grant(5'b11111, 1'b1, 1'b1, 5'b01000, 3'd3);
        accept_grant();

        check_grant(5'b11111, 1'b1, 1'b1, 5'b10000, 3'd4);

        $display("--------------------------------");
        $display("Total tests: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("========== ARBITER TEST PASS ==========");
        else
            $display("========== ARBITER TEST FAIL ==========");

        $finish;
    end

endmodule
