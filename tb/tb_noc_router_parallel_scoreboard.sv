`timescale 1ns/1ps

module tb_noc_router_parallel_scoreboard;

    localparam NUM_PORTS = 5;

    logic clk = 0;
    logic rst_n;
    logic [1:0] current_x, current_y;

    logic [NUM_PORTS-1:0] in_valid;
    logic [NUM_PORTS-1:0] in_vc;
    logic [NUM_PORTS-1:0][31:0] in_data;
    logic [NUM_PORTS-1:0] in_ready;

    logic [NUM_PORTS-1:0] out_ready;
    logic [NUM_PORTS-1:0] out_valid;
    logic [NUM_PORTS-1:0][31:0] out_data;

    logic [31:0] expected [0:NUM_PORTS-1];

    integer accepted = 0;
    integer received = 0;
    integer errors = 0;
    integer cycles = 0;
    integer p;

    logic [NUM_PORTS-1:0] seen;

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


    router_assertions assertions_inst (
        .clk(clk),
        .rst_n(rst_n),
        .vc_valid(dut.vc_valid),
        .vc_data(dut.vc_data),
        .vc_grant(dut.vc_grant),
        .grant_out(dut.grant_out),
        .route_locked(dut.route_locked),
        .locked_out(dut.locked_out),
        .out_ready(out_ready),
        .out_valid(out_valid),
        .out_data(out_data)
    );

    reservation_assertions reservation_assertions_inst (
        .clk(clk),
        .rst_n(rst_n),
        .vc_grant(dut.vc_grant),
        .grant_out(dut.grant_out),
        .vc_data(dut.vc_data),
        .route_locked(dut.route_locked),
        .locked_out(dut.locked_out)
    );

    router_coverage coverage_inst (
        .clk(clk),
        .rst_n(rst_n),
        .vc_valid(dut.vc_valid),
        .vc_data(dut.vc_data),
        .route_vc_req(dut.route_vc_req),
        .route_vc_out(dut.route_vc_out),
        .vc_grant(dut.vc_grant),
        .grant_out(dut.grant_out),
        .out_ready(out_ready)
    );

    always #5 clk = ~clk;

    function automatic [31:0] make_single(
        input logic [1:0] x,
        input logic [1:0] y,
        input logic [25:0] payload
    );
        make_single = {x, y, 2'b11, payload};
    endfunction

    // Monitor all input and output handshakes.
    always @(posedge clk) begin
        if (rst_n) begin

            for (integer i = 0; i < NUM_PORTS; i = i + 1) begin
                if (in_valid[i] && in_ready[i])
                    accepted = accepted + 1;
            end

            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                if (out_valid[o] && out_ready[o]) begin
                    received = received + 1;

                    if (seen[o]) begin
                        $display("FAIL: Duplicate output %0d", o);
                        errors = errors + 1;
                    end
                    else if (out_data[o] !== expected[o]) begin
                        $display("FAIL: Output %0d mismatch", o);
                        $display("Expected %h, got %h",
                                 expected[o], out_data[o]);
                        errors = errors + 1;
                    end
                    else begin
                        $display("PASS: Output %0d matched %h",
                                 o, out_data[o]);
                    end

                    seen[o] = 1'b1;
                end
            end
        end
    end

    initial begin
        rst_n = 0;
        current_x = 1;
        current_y = 1;

        in_valid = '0;
        in_vc = '0;
        in_data = '0;
        out_ready = '0;
        seen = '0;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Each input targets a different output.
        // North=0, South=1, East=2, West=3, Local=4.
        expected[0] = make_single(1, 0, 26'h101);
        expected[1] = make_single(1, 2, 26'h102);
        expected[2] = make_single(2, 1, 26'h103);
        expected[3] = make_single(0, 1, 26'h104);
        expected[4] = make_single(1, 1, 26'h105);

        $display("========================================");
        $display("DAY 10: PARALLEL OUTPUT SCOREBOARD");
        $display("========================================");

        // Inject all five flits on the same clock edge.
        in_valid = '1;

        for (p = 0; p < NUM_PORTS; p = p + 1)
            in_data[p] = expected[p];

        #1;
        for (p = 0; p < NUM_PORTS; p = p + 1) begin
            if (in_ready[p] !== 1'b1) begin
                $display("FAIL: Input %0d not ready", p);
                errors = errors + 1;
            end
        end

        @(posedge clk);
        #1;
        @(negedge clk);
        in_valid = '0;

        // Hold all outputs blocked for three cycles.
        repeat (3) @(posedge clk);
        #1;

        if (out_valid !== '0) begin
            $display("FAIL: Output valid during backpressure");
            errors = errors + 1;
        end
        else
            $display("PASS: Backpressure prevents transfers");

        @(negedge clk);
        out_ready = '1;

        // Allow all five outputs to drain.
        cycles = 0;
        while (received < NUM_PORTS && cycles < 30) begin
            @(negedge clk);
            cycles = cycles + 1;
        end

        // Check for unexpected additional transfers.
        repeat (3) @(negedge clk);

        if (accepted != NUM_PORTS) begin
            $display("FAIL: Accepted %0d instead of 5", accepted);
            errors = errors + 1;
        end

        if (received != NUM_PORTS) begin
            $display("FAIL: Received %0d instead of 5", received);
            errors = errors + 1;
        end

        if (seen !== 5'b11111) begin
            $display("FAIL: Missing output transfers: %b", seen);
            errors = errors + 1;
        end

        $display("----------------------------------------");
        $display("Accepted: %0d", accepted);
        $display("Received: %0d", received);
        $display("Errors:   %0d", errors);

        if (errors == 0)
            $display("RESULT: PARALLEL SCOREBOARD PASS");
        else
            $display("RESULT: PARALLEL SCOREBOARD FAIL");

        coverage_inst.print_coverage();
        $finish;
    end

endmodule
