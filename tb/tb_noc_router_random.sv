`timescale 1ns/1ps

module tb_noc_router_random;

    localparam NUM_PORTS = 5;
    localparam NUM_PACKETS = 100;
    localparam MAX_CYCLES = 2000;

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

    logic [31:0] expected [0:NUM_PACKETS-1];
    logic [NUM_PACKETS-1:0] accepted_id;
    logic [NUM_PACKETS-1:0] received_id;

    integer expected_port [0:NUM_PACKETS-1];

    integer sent = 0;
    integer received = 0;
    integer errors = 0;
    integer cycles = 0;

    integer next_id = 0;
    integer seed = 12345;
    integer r;

    integer input_count [0:NUM_PORTS-1];
    integer output_count [0:NUM_PORTS-1];
    integer vc_count [0:1];
    integer stall_cycles = 0;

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

    always #5 clk = ~clk;

    function automatic [31:0] make_single(
        input integer destination,
        input integer id
    );
        logic [1:0] x, y;
        begin
            case (destination)
                0: begin x = 1; y = 0; end
                1: begin x = 1; y = 2; end
                2: begin x = 2; y = 1; end
                3: begin x = 0; y = 1; end
                default: begin x = 1; y = 1; end
            endcase

            make_single = {x, y, 2'b11, 10'h155, id[15:0]};
        end
    endfunction

    // Every accepted input is registered by its unique ID.
    // Every output transfer is checked against that ID.
    always @(posedge clk) begin
        if (rst_n) begin

            for (integer i = 0; i < NUM_PORTS; i = i + 1) begin
                if (in_valid[i] && in_ready[i]) begin
                    integer id;
                    id = in_data[i] & 32'h0000ffff;

                    if (id < 0 || id >= NUM_PACKETS) begin
                        $display("FAIL: Invalid accepted ID %0d", id);
                        errors = errors + 1;
                    end
                    else if (accepted_id[id]) begin
                        $display("FAIL: Duplicate input ID %0d", id);
                        errors = errors + 1;
                    end
                    else begin
                        accepted_id[id] = 1'b1;
                        sent = sent + 1;
                        input_count[i] = input_count[i] + 1;
                        vc_count[in_vc[i]] =
                            vc_count[in_vc[i]] + 1;
                    end
                end
            end

            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                if (out_valid[o] && out_ready[o]) begin
                    integer id;
                    id = out_data[o] & 32'h0000ffff;

                    if (id < 0 || id >= NUM_PACKETS) begin
                        $display("FAIL: Invalid output ID %0d", id);
                        errors = errors + 1;
                    end
                    else if (!accepted_id[id]) begin
                        $display("FAIL: Unaccepted output ID %0d", id);
                        errors = errors + 1;
                    end
                    else if (received_id[id]) begin
                        $display("FAIL: Duplicate output ID %0d", id);
                        errors = errors + 1;
                    end
                    else begin
                        received_id[id] = 1'b1;
                        received = received + 1;
                        output_count[o] = output_count[o] + 1;

                        if (out_data[o] !== expected[id] ||
                            o != expected_port[id]) begin
                            $display("FAIL: Packet ID %0d mismatch", id);
                            $display("Expected port %0d data %h",
                                     expected_port[id], expected[id]);
                            $display("Actual port %0d data %h",
                                     o, out_data[o]);
                            errors = errors + 1;
                        end
                    end
                end
            end

            if (out_ready != '1)
                stall_cycles = stall_cycles + 1;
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

        accepted_id = '0;
        received_id = '0;

        for (integer i = 0; i < NUM_PORTS; i = i + 1) begin
            input_count[i] = 0;
            output_count[i] = 0;
        end

        vc_count[0] = 0;
        vc_count[1] = 0;

        // Optional deterministic seed.
        if ($value$plusargs("SEED=%d", seed))
            $display("Using seed: %0d", seed);
        else
            $display("Using default seed: %0d", seed);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("========================================");
        $display("DAY 10: RANDOMIZED ROUTER VERIFICATION");
        $display("========================================");

        // Drive new requests on falling edges.
        while ((sent < NUM_PACKETS || received < NUM_PACKETS) &&
               cycles < MAX_CYCLES) begin

            @(negedge clk);

            // Randomize output readiness.
            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                r = $random(seed);
                out_ready[o] = ((r & 32'h7fffffff) % 4 != 0);
            end

            // Clear requests, then generate at most one new
            // packet per cycle.
            in_valid = '0;

            if (next_id < NUM_PACKETS) begin
                integer port;
                integer vc;
                integer dest;

                r = $random(seed);
                port = (r & 32'h7fffffff) % NUM_PORTS;

                r = $random(seed);
                vc = (r & 32'h7fffffff) % 2;

                r = $random(seed);
                dest = (r & 32'h7fffffff) % NUM_PORTS;

                if (in_ready[port]) begin
                    in_valid[port] = 1'b1;
                    in_vc[port] = vc;
                    in_data[port] = make_single(dest, next_id);

                    expected[next_id] = in_data[port];
                    expected_port[next_id] = dest;

                    next_id = next_id + 1;
                end
            end

            cycles = cycles + 1;
        end

        // Stop driving and allow remaining packets to drain.
        @(negedge clk);
        in_valid = '0;
        out_ready = '1;

        repeat (20) @(negedge clk);

        for (integer id = 0; id < NUM_PACKETS; id = id + 1) begin
            if (!accepted_id[id] || !received_id[id]) begin
                $display("FAIL: Packet ID %0d incomplete", id);
                errors = errors + 1;
            end
        end

        $display("----------------------------------------");
        $display("Cycles:   %0d", cycles);
        $display("Accepted: %0d", sent);
        $display("Received: %0d", received);
        $display("Stall cycles: %0d", stall_cycles);

        for (integer p = 0; p < NUM_PORTS; p = p + 1)
            $display("Port %0d: input=%0d output=%0d",
                     p, input_count[p], output_count[p]);

        $display("VC0 accepted: %0d", vc_count[0]);
        $display("VC1 accepted: %0d", vc_count[1]);
        $display("Errors: %0d", errors);

        if (errors == 0 &&
            sent == NUM_PACKETS &&
            received == NUM_PACKETS)
            $display("RESULT: RANDOM TEST PASS");
        else
            $display("RESULT: RANDOM TEST FAIL");

        $finish;
    end

endmodule
