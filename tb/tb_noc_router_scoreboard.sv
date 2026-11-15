`timescale 1ns/1ps

module tb_noc_router_scoreboard;

    localparam NUM_PORTS = 5;
    localparam MAX_FLITS = 32;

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

    logic [31:0] expected [0:MAX_FLITS-1];

    integer write_ptr = 0;
    integer read_ptr = 0;
    integer errors = 0;
    integer accepted = 0;
    integer received = 0;
    integer cycles = 0;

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

    function automatic [31:0] make_flit(
        input logic [1:0] flit_type,
        input logic [25:0] payload
    );
        make_flit = {2'd2, 2'd1, flit_type, payload};
    endfunction

    // Observe transfers at rising clock edges.
    // Input 0 VC0 is the only source in this first test.
    // Its packets travel to East (output 2).
    always @(posedge clk) begin
        if (rst_n) begin

            if (in_valid[0] && in_ready[0]) begin
                if (write_ptr >= MAX_FLITS) begin
                    $display("FAIL: Expected queue overflow");
                    errors = errors + 1;
                end
                else begin
                    expected[write_ptr] = in_data[0];
                    write_ptr = write_ptr + 1;
                    accepted = accepted + 1;
                end
            end

            if (out_valid[2] && out_ready[2]) begin
                if (read_ptr >= write_ptr) begin
                    $display("FAIL: Unexpected output flit %h",
                             out_data[2]);
                    errors = errors + 1;
                end
                else if (out_data[2] !== expected[read_ptr]) begin
                    $display("FAIL: Flit mismatch at index %0d",
                             read_ptr);
                    $display("Expected: %h", expected[read_ptr]);
                    $display("Actual:   %h", out_data[2]);
                    errors = errors + 1;
                end
                else begin
                    $display("PASS: Scoreboard matched flit %0d: %h",
                             read_ptr, out_data[2]);
                end

                read_ptr = read_ptr + 1;
                received = received + 1;
            end

            // No output other than East should transfer.
            for (integer p = 0; p < NUM_PORTS; p = p + 1) begin
                if (p != 2 && out_valid[p] && out_ready[p]) begin
                    $display("FAIL: Unexpected transfer on output %0d", p);
                    errors = errors + 1;
                end
            end
        end
    end

    // Drive one flit using ready-valid handshake.
    task automatic send_flit(input logic [31:0] flit);
        integer wait_cycles;
        begin
            @(negedge clk);
            in_valid[0] = 1'b1;
            in_vc[0] = 1'b0;
            in_data[0] = flit;

            wait_cycles = 0;
            do begin
                @(posedge clk);
                wait_cycles = wait_cycles + 1;

                if (wait_cycles > 50) begin
                    $display("FAIL: Input handshake timeout");
                    errors = errors + 1;
                    $finish;
                end
            end while (in_ready[0] !== 1'b1);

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

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("========================================");
        $display("DAY 10: PACKET SCOREBOARD");
        $display("========================================");

        // Packet 1: HEADER, BODY, BODY, TAIL.
        send_flit(make_flit(2'b00, 26'h001));
        send_flit(make_flit(2'b01, 26'h002));
        send_flit(make_flit(2'b01, 26'h003));
        send_flit(make_flit(2'b10, 26'h004));

        // Packet 2: Single-flit packet.
        send_flit(make_flit(2'b11, 26'h005));

        // Packet 3: HEADER, BODY, TAIL.
        send_flit(make_flit(2'b00, 26'h006));
        send_flit(make_flit(2'b01, 26'h007));
        send_flit(make_flit(2'b10, 26'h008));

        // Wait for all accepted flits to leave the router.
        cycles = 0;
        while (received < 8 && cycles < 100) begin
            @(negedge clk);
            cycles = cycles + 1;
        end

        if (accepted != 8) begin
            $display("FAIL: Expected 8 accepted flits, got %0d",
                     accepted);
            errors = errors + 1;
        end

        if (received != 8) begin
            $display("FAIL: Expected 8 output flits, got %0d",
                     received);
            errors = errors + 1;
        end

        if (write_ptr != read_ptr) begin
            $display("FAIL: Scoreboard has %0d unmatched flits",
                     write_ptr - read_ptr);
            errors = errors + 1;
        end

        $display("----------------------------------------");
        $display("Accepted: %0d", accepted);
        $display("Received: %0d", received);
        $display("Errors:   %0d", errors);

        if (errors == 0)
            $display("RESULT: SCOREBOARD PASS");
        else
            $display("RESULT: SCOREBOARD FAIL");

        $finish;
    end

endmodule
