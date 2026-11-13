`timescale 1ns/1ps

module tb_route_request_unit;

    localparam DATA_WIDTH = 32;
    localparam NUM_PORTS  = 5;
    localparam NUM_VCS    = 2;
    localparam NUM_REQ    = NUM_PORTS * NUM_VCS;

    logic [1:0] current_x, current_y;

    logic [NUM_REQ-1:0] vc_valid;
    logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data;

    logic [NUM_REQ-1:0] route_locked;
    logic [NUM_REQ-1:0][2:0] locked_out;

    logic [NUM_REQ-1:0] vc_req;
    logic [NUM_REQ-1:0][2:0] vc_out;

    integer errors = 0;
    integer tests = 0;

    route_request_unit dut (
        .current_x(current_x),
        .current_y(current_y),
        .vc_valid(vc_valid),
        .vc_data(vc_data),
        .route_locked(route_locked),
        .locked_out(locked_out),
        .vc_req(vc_req),
        .vc_out(vc_out)
    );

    task automatic check_lane(
        input integer lane,
        input logic expected_req,
        input logic [2:0] expected_out,
        input string test_name
    );
        begin
            tests = tests + 1;

            if ((vc_req[lane] !== expected_req) ||
                (vc_out[lane] !== expected_out)) begin
                errors = errors + 1;
                $display("FAIL: %s | lane=%0d req=%b out=%b",
                         test_name, lane, vc_req[lane], vc_out[lane]);
            end
            else begin
                $display("PASS: %s | lane=%0d", test_name, lane);
            end
        end
    endtask

    initial begin
        current_x = 2'd1;
        current_y = 2'd1;

        vc_valid = '0;
        vc_data = '0;
        route_locked = '0;
        locked_out = '0;

        // Header flits: test all five XY directions.
        vc_valid[0] = 1'b1;
        vc_data[0] = {2'd2, 2'd1, 2'b00, 26'd1}; // East

        vc_valid[1] = 1'b1;
        vc_data[1] = {2'd0, 2'd1, 2'b00, 26'd2}; // West

        vc_valid[2] = 1'b1;
        vc_data[2] = {2'd1, 2'd0, 2'b00, 26'd3}; // North

        vc_valid[3] = 1'b1;
        vc_data[3] = {2'd1, 2'd2, 2'b00, 26'd4}; // South

        vc_valid[4] = 1'b1;
        vc_data[4] = {2'd1, 2'd1, 2'b00, 26'd5}; // Local

        // Single-flit packet: destination is decoded directly.
        vc_valid[5] = 1'b1;
        vc_data[5] = {2'd2, 2'd1, 2'b11, 26'd6}; // East

        // Body and tail: use their previously reserved routes.
        vc_valid[6] = 1'b1;
        vc_data[6] = {2'd0, 2'd0, 2'b01, 26'd7};
        route_locked[6] = 1'b1;
        locked_out[6] = 3'd3; // West

        vc_valid[7] = 1'b1;
        vc_data[7] = {2'd0, 2'd0, 2'b10, 26'd8};
        route_locked[7] = 1'b1;
        locked_out[7] = 3'd0; // North

        // Body without reservation must not request.
        vc_valid[8] = 1'b1;
        vc_data[8] = {2'd2, 2'd2, 2'b01, 26'd9};

        // Invalid VC must not request, even with a header.
        vc_valid[9] = 1'b0;
        vc_data[9] = {2'd2, 2'd2, 2'b00, 26'd10};

        #2;

        $display("\n===== HEADER AND SINGLE ROUTING =====");
        check_lane(0, 1'b1, 3'd2, "Header East");
        check_lane(1, 1'b1, 3'd3, "Header West");
        check_lane(2, 1'b1, 3'd0, "Header North");
        check_lane(3, 1'b1, 3'd1, "Header South");
        check_lane(4, 1'b1, 3'd4, "Header Local");
        check_lane(5, 1'b1, 3'd2, "Single East");

        $display("\n===== BODY AND TAIL ROUTE RESERVATION =====");
        check_lane(6, 1'b1, 3'd3, "Body uses locked West route");
        check_lane(7, 1'b1, 3'd0, "Tail uses locked North route");
        check_lane(8, 1'b0, 3'd0, "Body without route lock");
        check_lane(9, 1'b0, 3'd0, "Invalid VC");

        // Remove reservations: body and tail must stop requesting.
        route_locked = '0;
        #2;

        $display("\n===== RESERVATION REMOVAL =====");
        check_lane(6, 1'b0, 3'd0, "Body after route unlock");
        check_lane(7, 1'b0, 3'd0, "Tail after route unlock");

        $display("\n==================================");
        $display("Total tests: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("========== ROUTE REQUEST TEST PASS ==========");
        else
            $display("========== ROUTE REQUEST TEST FAIL ==========");

        $finish;
    end

endmodule
