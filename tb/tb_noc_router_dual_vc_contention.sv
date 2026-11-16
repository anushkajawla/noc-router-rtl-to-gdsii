`timescale 1ns/1ps

module tb_noc_router_dual_vc_contention;

    localparam NUM_PORTS = 5;
    localparam EAST = 2;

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

    logic [31:0] expected [0:5];

    integer accepted = 0;
    integer received = 0;
    integer errors = 0;
    integer cycles = 0;
    integer blocked_cycles = 0;

    noc_router dut (
        .clk(clk), .rst_n(rst_n),
        .current_x(current_x), .current_y(current_y),
        .in_valid(in_valid), .in_vc(in_vc),
        .in_data(in_data), .in_ready(in_ready),
        .out_ready(out_ready), .out_valid(out_valid),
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

    function automatic [31:0] make_flit(
        input logic [1:0] flit_type,
        input logic [25:0] payload
    );
        make_flit = {2'd2, 2'd1, flit_type, payload};
    endfunction

    // Monitor actual output transfers.
    always @(posedge clk) begin
        if (rst_n) begin
            if (in_valid[0] && in_ready[0])
                accepted = accepted + 1;

            if (out_valid[EAST] && out_ready[EAST]) begin
                if (received >= 6) begin
                    $display("FAIL: Unexpected extra output");
                    errors = errors + 1;
                end
                else if (out_data[EAST] !== expected[received]) begin
                    $display("FAIL: Output mismatch at %0d", received);
                    $display("Expected: %h", expected[received]);
                    $display("Actual:   %h", out_data[EAST]);
                    errors = errors + 1;
                end
                else begin
                    $display("PASS: Flit %0d matched %h",
                             received, out_data[EAST]);
                end

                received = received + 1;
            end

            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                if (o != EAST && out_valid[o] && out_ready[o]) begin
                    $display("FAIL: Unexpected output port %0d", o);
                    errors = errors + 1;
                end
            end

            if (!out_ready[EAST])
                blocked_cycles = blocked_cycles + 1;
        end
    end

    // Send a flit and hold it until accepted.
    task automatic push_flit(
        input integer vc,
        input logic [31:0] flit
    );
        integer wait_cycles;
        logic accepted_now;
        begin
            @(negedge clk);
            in_valid[0] = 1'b1;
            in_vc[0] = vc[0];
            in_data[0] = flit;

            wait_cycles = 0;
            accepted_now = 0;

            while (!accepted_now && wait_cycles < 100) begin
                @(posedge clk);
                accepted_now = (in_ready[0] === 1'b1);
                wait_cycles = wait_cycles + 1;
            end

            if (!accepted_now) begin
                $display("FAIL: Input handshake timeout");
                errors = errors + 1;
            end

            @(negedge clk);
            in_valid[0] = 1'b0;
        end
    endtask

    initial begin
        rst_n = 0;
        current_x = 1;
        current_y = 1;

        in_valid = '0;
        in_vc = '0;
        in_data = '0;
        out_ready = '1;

        expected[0] = make_flit(2'b00, 26'h001);
        expected[1] = make_flit(2'b01, 26'h002);
        expected[2] = make_flit(2'b10, 26'h003);

        expected[3] = make_flit(2'b00, 26'h101);
        expected[4] = make_flit(2'b01, 26'h102);
        expected[5] = make_flit(2'b10, 26'h103);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("========================================");
        $display("DAY 10: DUAL-VC PACKET CONTENTION");
        $display("========================================");

        // VC0 establishes East reservation.
        push_flit(0, expected[0]);

        // Wait for VC0 HEADER to transfer.
        cycles = 0;
        while (received < 1 && cycles < 30) begin
            @(negedge clk);
            cycles = cycles + 1;
        end

        if (received != 1 || dut.route_locked[0] !== 1'b1) begin
            $display("FAIL: VC0 did not establish East reservation");
            errors = errors + 1;
        end

        // Block East before introducing competing traffic.
        @(negedge clk);
        out_ready[EAST] = 0;

        // VC1 requests the same reserved output.
        push_flit(1, expected[3]);

        // VC0 continues its packet.
        push_flit(0, expected[1]);
        push_flit(0, expected[2]);

        // VC1 continues its packet.
        push_flit(1, expected[4]);
        push_flit(1, expected[5]);

        if (dut.route_locked[0] !== 1'b1) begin
            $display("FAIL: VC0 lost reservation during backpressure");
            errors = errors + 1;
        end

        if (dut.route_locked[1] !== 1'b0) begin
            $display("FAIL: VC1 incorrectly acquired East");
            errors = errors + 1;
        end

        // Release East.
        @(negedge clk);
        out_ready[EAST] = 1;

        cycles = 0;
        while (received < 6 && cycles < 100) begin
            @(negedge clk);
            cycles = cycles + 1;
        end

        repeat (3) @(negedge clk);

        if (accepted != 6) begin
            $display("FAIL: Accepted %0d instead of 6", accepted);
            errors = errors + 1;
        end

        if (received != 6) begin
            $display("FAIL: Received %0d instead of 6", received);
            errors = errors + 1;
        end

        if (dut.route_locked !== '0) begin
            $display("FAIL: Reservation remains active");
            errors = errors + 1;
        end

        $display("----------------------------------------");
        $display("Accepted: %0d", accepted);
        $display("Received: %0d", received);
        $display("Blocked cycles: %0d", blocked_cycles);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("RESULT: DUAL VC CONTENTION PASS");
        else
            $display("RESULT: DUAL VC CONTENTION FAIL");

        coverage_inst.print_coverage();
        $finish;
    end

endmodule
