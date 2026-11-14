`timescale 1ns/1ps

module tb_route_reservation;

    localparam NUM_PORTS = 5;
    localparam NUM_VCS   = 2;
    localparam NUM_REQ   = NUM_PORTS * NUM_VCS;

    localparam HEADER = 2'b00;
    localparam BODY   = 2'b01;
    localparam TAIL   = 2'b10;
    localparam SINGLE = 2'b11;

    logic clk;
    logic rst_n;

    logic [NUM_REQ-1:0][2:0] vc_out;
    logic [NUM_REQ-1:0][31:0] vc_data;
    logic [NUM_REQ-1:0] vc_grant;
    logic [NUM_REQ-1:0][2:0] grant_out;

    logic [NUM_REQ-1:0] route_locked;
    logic [NUM_REQ-1:0][2:0] locked_out;
    logic [NUM_REQ-1:0] request_allowed;

    integer errors;
    integer checks;

    route_reservation dut (
        .clk(clk),
        .rst_n(rst_n),
        .vc_out(vc_out),
        .vc_data(vc_data),
        .vc_grant(vc_grant),
        .grant_out(grant_out),
        .route_locked(route_locked),
        .locked_out(locked_out),
        .request_allowed(request_allowed)
    );

    always #5 clk = ~clk;

    task automatic check(
        input logic condition,
        input string message
    );
        begin
            checks = checks + 1;
            if (condition !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: %s", message);
            end
            else begin
                $display("PASS: %s", message);
            end
        end
    endtask

    task automatic transfer(
        input integer index,
        input logic [1:0] flit_type,
        input logic [2:0] output_port
    );
        begin
            @(negedge clk);
            vc_data[index] = {flit_type, 26'b0};
            vc_grant[index] = 1'b1;
            grant_out[index] = output_port;

            @(posedge clk);
            #1;
            vc_grant[index] = 1'b0;
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;
        errors = 0;
        checks = 0;

        vc_out = '0;
        vc_data = '0;
        vc_grant = '0;
        grant_out = '0;

        // Reset
        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        check(route_locked == '0,
              "Reset clears all route reservations");

        // Test 1: Header grant reserves output 2 for VC 0.
        vc_out[0] = 3'd2;
        transfer(0, HEADER, 3'd2);

        check(route_locked[0] == 1'b1,
              "Header grant activates reservation");

        check(locked_out[0] == 3'd2,
              "Header grant records the allocated output");

        // Test 2: Another VC requesting output 2 is blocked.
        vc_out[1] = 3'd2;
        #1;

        check(request_allowed[0] == 1'b1,
              "Reservation owner remains allowed");

        check(request_allowed[1] == 1'b0,
              "Other VC is blocked from reserved output");

        // Test 3: A different output remains available.
        vc_out[2] = 3'd3;
        #1;

        check(request_allowed[2] == 1'b1,
              "Request for an unreserved output remains allowed");

        // Test 4: Body grant does not release the reservation.
        transfer(0, BODY, 3'd2);

        check(route_locked[0] == 1'b1,
              "Body transfer keeps reservation active");

        // Test 5: No grant means no reservation release.
        @(negedge clk);
        vc_data[0] = {TAIL, 26'b0};
        vc_grant[0] = 1'b0;

        @(posedge clk);
        #1;

        check(route_locked[0] == 1'b1,
              "Untransferred tail does not release reservation");

        // Test 6: Successful tail grant releases the reservation.
        transfer(0, TAIL, 3'd2);

        check(route_locked[0] == 1'b0,
              "Successful tail transfer releases reservation");

        check(locked_out[0] == 3'd0,
              "Released reservation clears stored output");

        #1;
        check(request_allowed[1] == 1'b1,
              "Previously blocked VC becomes allowed after release");

        // Test 7: Single-flit packet does not reserve an output.
        transfer(3, SINGLE, 3'd4);

        check(route_locked[3] == 1'b0,
              "Single-flit packet does not create a reservation");

        // Test 8: Independent VCs can reserve different outputs.
        transfer(4, HEADER, 3'd1);
        transfer(5, HEADER, 3'd3);

        check(route_locked[4] && route_locked[5],
              "Independent headers create two reservations");

        check(locked_out[4] == 3'd1 &&
              locked_out[5] == 3'd3,
              "Independent reservations store separate outputs");

        // Test 9: Both reservations protect their outputs.
        vc_out[6] = 3'd1;
        vc_out[7] = 3'd3;
        #1;

        check(request_allowed[6] == 1'b0 &&
              request_allowed[7] == 1'b0,
              "Both reserved outputs block competing VCs");

        // Test 10: Reset clears all reservations.
        @(negedge clk);
        rst_n = 0;

        @(posedge clk);
        #1;

        check(route_locked == '0,
              "Reset clears multiple active reservations");

        check(locked_out == '0,
              "Reset clears all stored output destinations");

        $display("\n==================================");
        $display("ROUTE RESERVATION TEST SUMMARY");
        $display("Checks: %0d", checks);
        $display("Errors: %0d", errors);
        $display("==================================");

        if (errors == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TESTS FAILED");

        $finish;
    end

endmodule
