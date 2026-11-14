`timescale 1ns/1ps

module tb_noc_router_multiflit;

    localparam NUM_PORTS = 5;

    localparam HEADER = 2'b00;
    localparam BODY   = 2'b01;
    localparam TAIL   = 2'b10;
    localparam SINGLE = 2'b11;

    logic clk, rst_n;

    logic [1:0] current_x, current_y;

    logic [NUM_PORTS-1:0] in_valid;
    logic [NUM_PORTS-1:0] in_vc;
    logic [NUM_PORTS-1:0][31:0] in_data;
    logic [NUM_PORTS-1:0] in_ready;

    logic [NUM_PORTS-1:0] out_ready;
    logic [NUM_PORTS-1:0] out_valid;
    logic [NUM_PORTS-1:0][31:0] out_data;

    integer errors;
    integer checks;
    integer cycles;
    integer found;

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
        input logic [1:0] flit_type,
        input logic [25:0] payload
    );
        make_flit = {2'd2, 2'd1, flit_type, payload};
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

    // Insert one flit into the selected physical input, VC0.
    task automatic push_flit(
        input integer port,
        input logic [31:0] flit
    );
        begin
            @(negedge clk);
            in_valid[port] = 1'b1;
            in_vc[port] = 1'b0;
            in_data[port] = flit;

            #1;
            if (in_ready[port] !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: Input %0d was not ready", port);
            end

            @(posedge clk);
            #1;

            @(negedge clk);
            in_valid[port] = 1'b0;
        end
    endtask

    // Wait for an East transfer and check the transferred flit.
    // The next positive edge consumes the granted flit.
    task automatic expect_east(
        input logic [31:0] expected,
        input string message
    );
        begin
            found = 0;

            // Check immediately: a flit may already be presenting
            // a valid transfer at the current simulation time.
            for (cycles = 0; cycles < 20; cycles = cycles + 1) begin
                #1;

                if (out_valid[2] === 1'b1) begin
                    found = 1;
                    check(out_data[2] === expected, message);

                    // Consume the flit on the next rising edge.
                    @(posedge clk);
                    #1;
                    cycles = 20;
                end
                else begin
                    @(negedge clk);
                end
            end

            if (found == 0) begin
                check(1'b0, {message, " - timeout"});
            end
        end
    endtask

    logic [31:0] header0;
    logic [31:0] body0;
    logic [31:0] tail0;
    logic [31:0] contender;

    initial begin
        clk = 0;
        rst_n = 0;

        current_x = 1;
        current_y = 1;

        in_valid = '0;
        in_vc = '0;
        in_data = '0;

        out_ready = '1;

        errors = 0;
        checks = 0;

        header0   = make_flit(HEADER, 26'h000001);
        body0     = make_flit(BODY,   26'h123456);
        tail0     = make_flit(TAIL,   26'hABCDEF);
        contender = make_flit(SINGLE, 26'h555555);

        // Reset
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("\nTEST 1: Header establishes East reservation");

        push_flit(0, header0);
        expect_east(header0, "Input 0 header transfers to East");

        $display("\nTEST 2: Backpressure while packet owns East");

        // Stall East after the header has transferred.
        out_ready[2] = 0;

        push_flit(0, body0);
        push_flit(0, tail0);

        // A competing input requests East while the route is reserved.
        push_flit(1, contender);

        @(negedge clk);
        check(out_valid[2] == 1'b0,
              "East backpressure prevents transfer");

        $display("\nTEST 3: Owner retains East after backpressure");

        // Release backpressure.
        out_ready[2] = 1;

        expect_east(body0,
                    "Input 0 body transfers before competing packet");

        expect_east(tail0,
                    "Input 0 tail transfers before competing packet");

        $display("\nTEST 4: Reserved output becomes available");

        expect_east(contender,
                    "Input 1 transfers after Input 0 tail releases East");

        // Check that all three input flits from Input 0 and the
        // competing flit have been consumed.
        @(negedge clk);
        check(out_valid[2] == 1'b0,
              "East output is idle after all transfers");

        $display("\n========================================");
        $display("MULTI-FLIT ROUTER TEST SUMMARY");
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
