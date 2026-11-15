`timescale 1ns/1ps

module tb_noc_router_random_multiflit;

    localparam NUM_PORTS = 5;
    localparam PACKETS = 30;
    localparam MAX_FLITS = PACKETS * 5;
    localparam MAX_CYCLES = 3000;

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

    logic [31:0] stimulus [0:MAX_FLITS-1];
    logic [31:0] expected [0:MAX_FLITS-1];

    integer total_flits = 0;
    integer accepted = 0;
    integer received = 0;
    integer errors = 0;
    integer cycles = 0;
    integer stall_cycles = 0;
    integer seed = 12345;
    integer r;
    integer packet_len;
    integer flit_type;

    noc_router dut (
        .clk(clk), .rst_n(rst_n),
        .current_x(current_x), .current_y(current_y),
        .in_valid(in_valid), .in_vc(in_vc),
        .in_data(in_data), .in_ready(in_ready),
        .out_ready(out_ready), .out_valid(out_valid),
        .out_data(out_data)
    );

    always #5 clk = ~clk;

    function automatic [31:0] make_flit(
        input integer kind,
        input integer flit_id
    );
        // Destination (2,1) routes East from router (1,1).
        make_flit = {2'd2, 2'd1, kind[1:0],
                     10'h155, flit_id[15:0]};
    endfunction

    // Scoreboard samples transfers at the active clock edge.
    always @(posedge clk) begin
        if (rst_n) begin
            if (in_valid[0] && in_ready[0]) begin
                if (accepted >= total_flits) begin
                    $display("FAIL: Unexpected input transfer");
                    errors = errors + 1;
                end
                else begin
                    expected[accepted] = in_data[0];
                    accepted = accepted + 1;
                end
            end

            if (out_valid[2] && out_ready[2]) begin
                if (received >= accepted) begin
                    $display("FAIL: Unexpected output transfer");
                    errors = errors + 1;
                end
                else if (out_data[2] !== expected[received]) begin
                    $display("FAIL: Sequence mismatch at %0d", received);
                    $display("Expected %h, actual %h",
                             expected[received], out_data[2]);
                    errors = errors + 1;
                end

                received = received + 1;
            end

            for (integer o = 0; o < NUM_PORTS; o = o + 1) begin
                if (o != 2 && out_valid[o] && out_ready[o]) begin
                    $display("FAIL: Unexpected output port %0d", o);
                    errors = errors + 1;
                end
            end

            if (!out_ready[2])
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

        if ($value$plusargs("SEED=%d", seed))
            $display("Using seed: %0d", seed);
        else
            $display("Using default seed: %0d", seed);

        // Generate complete packets before starting traffic.
        for (integer p = 0; p < PACKETS; p = p + 1) begin
            r = $random(seed);
            packet_len = 2 + ((r & 32'h7fffffff) % 4);

            for (integer f = 0; f < packet_len; f = f + 1) begin
                if (f == 0)
                    flit_type = 0;       // HEADER
                else if (f == packet_len - 1)
                    flit_type = 2;       // TAIL
                else
                    flit_type = 1;       // BODY

                stimulus[total_flits] =
                    make_flit(flit_type, total_flits);

                total_flits = total_flits + 1;
            end
        end

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("========================================");
        $display("DAY 10: RANDOMIZED MULTI-FLIT PACKETS");
        $display("========================================");
        $display("Packets generated: %0d", PACKETS);
        $display("Flits generated: %0d", total_flits);

        while (received < total_flits && cycles < MAX_CYCLES) begin
            @(negedge clk);

            // Hold the next flit until accepted.
            if (accepted < total_flits) begin
                in_valid[0] = 1'b1;
                in_vc[0] = 1'b0;
                in_data[0] = stimulus[accepted];
            end
            else begin
                in_valid[0] = 1'b0;
            end

            // Independently randomize East output readiness.
            r = $random(seed);
            out_ready = '1;
            out_ready[2] = ((r & 32'h7fffffff) % 4 != 0);

            @(posedge clk);
            #1;
            cycles = cycles + 1;
        end

        @(negedge clk);
        in_valid = '0;
        out_ready = '1;

        repeat (5) @(negedge clk);

        if (cycles >= MAX_CYCLES)
            $display("FAIL: Simulation timeout");

        if (accepted != total_flits) begin
            $display("FAIL: Missing accepted flits");
            errors = errors + 1;
        end

        if (received != total_flits) begin
            $display("FAIL: Missing output flits");
            errors = errors + 1;
        end

        if (cycles >= MAX_CYCLES)
            errors = errors + 1;

        $display("----------------------------------------");
        $display("Packets:  %0d", PACKETS);
        $display("Flits:    %0d", total_flits);
        $display("Accepted: %0d", accepted);
        $display("Received: %0d", received);
        $display("Cycles:   %0d", cycles);
        $display("Blocked cycles: %0d", stall_cycles);
        $display("Errors:   %0d", errors);

        if (errors == 0)
            $display("RESULT: RANDOM MULTIFLIT PASS");
        else
            $display("RESULT: RANDOM MULTIFLIT FAIL");

        $finish;
    end

endmodule
