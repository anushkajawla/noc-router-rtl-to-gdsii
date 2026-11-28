`timescale 1ns/1ps

module tb_rr_priority_encoder;

    localparam NUM_PORTS = 5;
    localparam PTR_WIDTH = 3;

    logic [NUM_PORTS-1:0] req;
    logic [PTR_WIDTH-1:0] priority_ptr;

    wire grant_valid;
    wire [PTR_WIDTH-1:0] grant_index;

    integer tests = 0;
    integer errors = 0;
    integer expected;
    integer index;

    rr_priority_encoder dut (
        .req(req),
        .priority_ptr(priority_ptr),
        .grant_valid(grant_valid),
        .grant_index(grant_index)
    );

    initial begin
        for (int ptr = 0; ptr < NUM_PORTS; ptr++) begin
            for (int mask = 0; mask < (1 << NUM_PORTS); mask++) begin

                priority_ptr = ptr;
                req = mask;
                expected = -1;

                for (int step = 0; step < NUM_PORTS; step++) begin
                    index = (ptr + step) % NUM_PORTS;

                    if (expected == -1 && req[index])
                        expected = index;
                end

                #1;
                tests++;

                if (expected == -1) begin
                    if (grant_valid !== 1'b0)
                        errors++;
                end
                else begin
                    if (grant_valid !== 1'b1 ||
                        grant_index !== expected)
                        errors++;
                end
            end
        end

        $display("-----------------------------");
        $display("Tests: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("PASS: Exhaustive RR encoder test");
        else
            $fatal(1, "FAIL: RR encoder test");

        $finish;
    end

endmodule
