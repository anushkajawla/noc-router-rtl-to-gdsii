`timescale 1ns/1ps

module tb_noc_router_concurrent_random;

    localparam NUM_PORTS = 5;
    localparam PER_PORT = 20;
    localparam TOTAL = NUM_PORTS * PER_PORT;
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

    logic [31:0] expected [0:TOTAL-1];
    integer expected_port [0:TOTAL-1];

    logic [TOTAL-1:0] accepted_id;
    logic [TOTAL-1:0] received_id;

    logic [NUM_PORTS-1:0] handshake_done;

    integer generated [0:NUM_PORTS-1];
    integer input_count [0:NUM_PORTS-1];
    integer output_count [0:NUM_PORTS-1];

    integer accepted = 0;
    integer received = 0;
    integer errors = 0;
    integer cycles = 0;
    integer stall_cycles = 0;
    integer simultaneous_cycles = 0;
    integer max_parallel = 0;

    integer seed = 12345;
    integer r;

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
        input integer dest,
        input integer id
    );
        logic [1:0] x, y;
        begin
            case (dest)
                0: begin x = 1; y = 0; end
                1: begin x = 1; y = 2; end
                2: begin x = 2; y = 1; end
                3: begin x = 0; y = 1; end
                default: begin x = 1; y = 1; end
            endcase

            make_single = {x, y, 2'b11, 10'h155, id[15:0]};
        end
    endfunction

    // Observe actual transfers at the rising clock edge.
    always @(posedge clk) begin
        if (rst_n) begin
            integer parallel_count;
            parallel_count = 0;

            for (integer p = 0; p < NUM_PORTS; p = p + 1) begin
                if (in_valid[p] && in_ready[p]) begin
                    integer id;

                    id = in_data[p] & 32'h0000ffff;
                    handshake_done[p] = 1'b1;
                    parallel_count = parallel_count + 1;

                    if (id < 0 || id >= TOTAL) begin
                        $display("FAIL: Invalid input ID %0d", id);
                        errors = errors + 1;
                    end
                    else if (accepted_id[id]) begin
                        $display("FAIL: Duplicate accepted ID %0d", id);
                        errors = errors + 1;
                    end
                    else begin
                        accepted_id[id] = 1'b1;
                        accepted = accepted + 1;
                        input_count[p] = input_count[p] + 1;
                    end
                end
            end

            if (parallel_count >= 2)
                simultaneous_cycles = simultaneous_cycles + 1;

            if (parallel_count > max_parallel)
                max_parallel = parallel_count;

            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                if (out_valid[o] && out_ready[o]) begin
                    integer id;

                    id = out_data[o] & 32'h0000ffff;

                    if (id < 0 || id >= TOTAL) begin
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
                            $display("FAIL: Output mismatch ID %0d", id);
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
        handshake_done = '0;

        accepted_id = '0;
        received_id = '0;

        for (integer p = 0; p < NUM_PORTS; p = p + 1) begin
            generated[p] = 0;
            input_count[p] = 0;
            output_count[p] = 0;
        end

        if ($value$plusargs("SEED=%d", seed))
            $display("Using seed: %0d", seed);
        else
            $display("Using default seed: %0d", seed);

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("========================================");
        $display("DAY 10: CONCURRENT RANDOM TRAFFIC");
        $display("========================================");

        // Every input has an independent pending request.
        // A request remains stable until handshake_done is set.
        while (received < TOTAL && cycles < MAX_CYCLES) begin

            @(negedge clk);

            for (integer p = 0; p < NUM_PORTS; p = p + 1) begin

                // Remove only requests accepted at a prior posedge.
                if (handshake_done[p])
                    in_valid[p] = 1'b0;

                handshake_done[p] = 1'b0;

                // Generate a new packet when this input is idle.
                if (!in_valid[p] && generated[p] < PER_PORT) begin
                    integer dest;
                    integer id;

                    id = p * PER_PORT + generated[p];

                    r = $random(seed);
                    dest = (r & 32'h7fffffff) % NUM_PORTS;

                    r = $random(seed);
                    in_vc[p] = (r & 32'h7fffffff) % 2;

                    in_data[p] = make_single(dest, id);
                    in_valid[p] = 1'b1;

                    expected[id] = in_data[p];
                    expected_port[id] = dest;

                    generated[p] = generated[p] + 1;
                end
            end

            // Random output backpressure: about 25% blocked.
            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                r = $random(seed);
                out_ready[o] = ((r & 32'h7fffffff) % 4 != 0);
            end

            cycles = cycles + 1;
        end

        @(negedge clk);
        in_valid = '0;
        out_ready = '1;

        repeat (5) @(negedge clk);

        for (integer id = 0; id < TOTAL; id = id + 1) begin
            if (!accepted_id[id] || !received_id[id]) begin
                $display("FAIL: Packet ID %0d incomplete", id);
                errors = errors + 1;
            end
        end

        if (simultaneous_cycles == 0) begin
            $display("FAIL: No simultaneous input transfers");
            errors = errors + 1;
        end

        $display("----------------------------------------");
        $display("Cycles: %0d", cycles);
        $display("Accepted: %0d", accepted);
        $display("Received: %0d", received);
        $display("Cycles with multiple accepted inputs: %0d",
                 simultaneous_cycles);
        $display("Maximum simultaneous inputs: %0d", max_parallel);
        $display("Backpressure cycles: %0d", stall_cycles);

        for (integer p = 0; p < NUM_PORTS; p = p + 1)
            $display("Port %0d: input=%0d output=%0d",
                     p, input_count[p], output_count[p]);

        $display("Errors: %0d", errors);

        if (errors == 0 && accepted == TOTAL && received == TOTAL)
            $display("RESULT: CONCURRENT RANDOM PASS");
        else
            $display("RESULT: CONCURRENT RANDOM FAIL");

        $finish;
    end

endmodule
