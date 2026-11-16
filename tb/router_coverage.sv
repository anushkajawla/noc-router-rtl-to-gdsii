`timescale 1ns/1ps

module router_coverage #(
    parameter NUM_PORTS = 5,
    parameter NUM_VCS = 2,
    parameter NUM_REQ = NUM_PORTS * NUM_VCS,
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic rst_n,

    input logic [NUM_REQ-1:0] vc_valid,
    input logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,
    input logic [NUM_REQ-1:0] route_vc_req,
    input logic [NUM_REQ-1:0][2:0] route_vc_out,
    input logic [NUM_REQ-1:0] vc_grant,
    input logic [NUM_REQ-1:0][2:0] grant_out,
    input logic [NUM_PORTS-1:0] out_ready
);

    integer cycles = 0;
    integer transfers = 0;
    integer vc_hits [0:NUM_VCS-1];
    integer type_hits [0:3];
    integer output_hits [0:NUM_PORTS-1];

    integer backpressure_cycles = 0;
    integer contention_cycles = 0;
    integer parallel_cycles = 0;
    integer max_parallel = 0;

    integer i, j, o, v, t;
    integer active_transfers;
    integer contenders;
    integer blocked;

    initial begin
        for (integer k = 0; k < NUM_VCS; k = k + 1)
            vc_hits[k] = 0;

        for (integer k = 0; k < 4; k = k + 1)
            type_hits[k] = 0;

        for (integer k = 0; k < NUM_PORTS; k = k + 1)
            output_hits[k] = 0;
    end

    always @(posedge clk) begin
        if (rst_n) begin
            cycles = cycles + 1;
            active_transfers = 0;
            blocked = 0;

            // Count successful flit transfers.
            for (i = 0; i < NUM_REQ; i = i + 1) begin
                if (vc_grant[i] === 1'b1) begin
                    transfers = transfers + 1;
                    active_transfers = active_transfers + 1;

                    v = i % NUM_VCS;
                    t = (vc_data[i] >> 26) & 2'b11;

                    vc_hits[v] = vc_hits[v] + 1;
                    type_hits[t] = type_hits[t] + 1;

                    if (grant_out[i] < NUM_PORTS)
                        output_hits[grant_out[i]] =
                            output_hits[grant_out[i]] + 1;
                end
            end

            if (active_transfers > 1)
                parallel_cycles = parallel_cycles + 1;

            if (active_transfers > max_parallel)
                max_parallel = active_transfers;

            // Count cycles with a valid routing request blocked
            // by output backpressure.
            for (i = 0; i < NUM_REQ; i = i + 1) begin
                if (route_vc_req[i] &&
                    route_vc_out[i] < NUM_PORTS &&
                    !out_ready[route_vc_out[i]])
                    blocked = 1;
            end

            if (blocked)
                backpressure_cycles = backpressure_cycles + 1;

            // Count cycles where two or more valid VCs request
            // the same output.
            for (o = 0; o < NUM_PORTS; o = o + 1) begin
                contenders = 0;

                for (j = 0; j < NUM_REQ; j = j + 1) begin
                    if (route_vc_req[j] &&
                        route_vc_out[j] == o)
                        contenders = contenders + 1;
                end

                if (contenders > 1) begin
                    contention_cycles = contention_cycles + 1;
                    // Counts output-contention events per cycle.
                end
            end
        end
    end

    task automatic print_coverage;
        begin
        $display("========================================");
        $display("DAY 11 FUNCTIONAL COVERAGE REPORT");
        $display("========================================");
        $display("Cycles: %0d", cycles);
        $display("Transfers: %0d", transfers);

        for (integer k = 0; k < NUM_VCS; k = k + 1)
            $display("VC%0d transfers: %0d", k, vc_hits[k]);

        $display("HEADER: %0d", type_hits[0]);
        $display("BODY:   %0d", type_hits[1]);
        $display("TAIL:   %0d", type_hits[2]);
        $display("SINGLE: %0d", type_hits[3]);

        for (integer k = 0; k < NUM_PORTS; k = k + 1)
            $display("Output %0d transfers: %0d",
                     k, output_hits[k]);

        $display("Backpressure cycles: %0d",
                 backpressure_cycles);
        $display("Contention events: %0d",
                 contention_cycles);
        $display("Parallel transfer cycles: %0d",
                 parallel_cycles);
        $display("Maximum parallel transfers: %0d",
                 max_parallel);
        $display("========================================");
        end
    endtask

endmodule
