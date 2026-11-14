`timescale 1ns/1ps

module tb_noc_router_advanced;

    localparam NUM_PORTS = 5;

    localparam HEADER = 2'b00;
    localparam BODY   = 2'b01;
    localparam TAIL   = 2'b10;

    logic clk, rst_n;
    logic [1:0] current_x, current_y;

    logic [NUM_PORTS-1:0] in_valid;
    logic [NUM_PORTS-1:0] in_vc;
    logic [NUM_PORTS-1:0][31:0] in_data;
    logic [NUM_PORTS-1:0] in_ready;

    logic [NUM_PORTS-1:0] out_ready;
    logic [NUM_PORTS-1:0] out_valid;
    logic [NUM_PORTS-1:0][31:0] out_data;

    integer checks, errors;
    integer cycles, found;

    logic [31:0] h0, b0, t0;
    logic [31:0] h1, b1, t1;

    noc_router #(
        .DATA_WIDTH(32),
        .NUM_PORTS(5),
        .DEPTH(4),
        .NUM_VCS(2)
    ) dut (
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

    always #5 clk = ~clk;

    function automatic [31:0] make_flit(
        input logic [1:0] dest_x,
        input logic [1:0] dest_y,
        input logic [1:0] flit_type,
        input logic [25:0] payload
    );
        make_flit = {dest_x, dest_y, flit_type, payload};
    endfunction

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

    // Insert a flit into a selected physical input and VC.
    task automatic push_flit(
        input integer port,
        input integer vc,
        input logic [31:0] flit
    );
        begin
            @(negedge clk);

            in_valid[port] = 1'b1;
            in_vc[port] = vc[0];
            in_data[port] = flit;

            #1;
            check(in_ready[port] === 1'b1,
                  "Input buffer accepts flit");

            @(posedge clk);
            #1;

            @(negedge clk);
            in_valid[port] = 1'b0;
        end
    endtask

    // Check a particular output and consume the granted flit.
    task automatic expect_output(
        input integer port,
        input logic [31:0] expected,
        input string message
    );
        begin
            found = 0;

            for (cycles = 0; cycles < 30; cycles = cycles + 1) begin
                #1;

                if (out_valid[port] === 1'b1) begin
                    found = 1;

                    check(out_data[port] === expected, message);

                    @(posedge clk);
                    #1;
                    cycles = 30;
                end
                else begin
                    @(negedge clk);
                end
            end

            if (found == 0)
                check(1'b0, {message, " - timeout"});
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;

        current_x = 1;
        current_y = 1;

        in_valid = '0;
        in_vc = '0;
        in_data = '0;

        out_ready = '1;

        checks = 0;
        errors = 0;

        // VC0 destination: East (2,1).
        h0 = make_flit(2, 1, HEADER, 26'h000001);
        b0 = make_flit(2, 1, BODY,   26'h000002);
        t0 = make_flit(2, 1, TAIL,   26'h000003);

        // VC1 destination: North (1,0).
        h1 = make_flit(1, 0, HEADER, 26'h000101);
        b1 = make_flit(1, 0, BODY,   26'h000102);
        t1 = make_flit(1, 0, TAIL,   26'h000103);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("\n========================================");
        $display("DAY 9: INDEPENDENT VC ROUTER VERIFICATION");
        $display("========================================");

        $display("\nTEST 1: VC0 establishes East reservation");

        push_flit(0, 0, h0);
        expect_output(2, h0, "VC0 HEADER transfers East");

        check(dut.route_locked[0] === 1'b1,
              "VC0 holds an active reservation");

        check(dut.locked_out[0] == 3'd2,
              "VC0 reservation records East");

        $display("\nTEST 2: VC1 establishes North reservation");

        push_flit(0, 1, h1);
        expect_output(0, h1, "VC1 HEADER transfers North");

        check(dut.route_locked[1] === 1'b1,
              "VC1 holds an active reservation");

        check(dut.locked_out[1] == 3'd0,
              "VC1 reservation records North");

        check(dut.route_locked[0] && dut.route_locked[1],
              "Both VCs hold reservations simultaneously");

        $display("\nTEST 3: Apply backpressure to both outputs");

        out_ready[2] = 0;
        out_ready[0] = 0;

        push_flit(0, 0, b0);
        push_flit(0, 0, t0);

        push_flit(0, 1, b1);
        push_flit(0, 1, t1);

        @(negedge clk);
        check(out_valid[2] == 1'b0 && out_valid[0] == 1'b0,
              "Both outputs remain blocked by backpressure");

        check(dut.route_locked[0] && dut.route_locked[1],
              "Backpressure preserves both reservations");

        $display("\nTEST 4: Release backpressure and check VC0 ordering");

        out_ready[2] = 1;

        expect_output(2, b0, "VC0 BODY transfers East");
        expect_output(2, t0, "VC0 TAIL transfers East");

        check(dut.route_locked[0] === 1'b0,
              "VC0 releases reservation after its TAIL");

        check(dut.route_locked[1] === 1'b1,
              "VC1 reservation remains active after VC0 release");

        $display("\nTEST 5: Check VC1 ordering and release");

        out_ready[0] = 1;

        expect_output(0, b1, "VC1 BODY transfers North");
        expect_output(0, t1, "VC1 TAIL transfers North");

        check(dut.route_locked[1] === 1'b0,
              "VC1 releases reservation after its TAIL");

        $display("\nTEST 6: Final output state");

        @(negedge clk);

        check(out_valid[2] == 1'b0 && out_valid[0] == 1'b0,
              "East and North outputs are idle");

        check(dut.route_locked == '0,
              "All packet reservations are released");

        $display("\n========================================");
        $display("DAY 9 ADVANCED TEST SUMMARY");
        $display("Checks: %0d", checks);
        $display("Errors: %0d", errors);
        $display("========================================");

        if (errors == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TESTS FAILED");

        $finish;
    end

endmodule
