`timescale 1ns/1ps

module tb_allocator_compare;

    localparam NUM_PORTS = 5;
    localparam NUM_VCS = 2;
    localparam NUM_REQ = NUM_PORTS * NUM_VCS;
    localparam TEST_CYCLES = 2000;

    logic clk = 0;
    logic rst_n = 0;

    logic [NUM_REQ-1:0] vc_req;
    logic [NUM_REQ-1:0][2:0] vc_out;
    logic [NUM_PORTS-1:0] out_ready;

    wire [NUM_REQ-1:0] grant_baseline;
    wire [NUM_REQ-1:0] grant_experiment;

    wire [NUM_REQ-1:0][2:0] out_baseline;
    wire [NUM_REQ-1:0][2:0] out_experiment;

    integer errors = 0;
    integer cycle;

    switch_allocator_baseline baseline (
        .clk(clk),
        .rst_n(rst_n),
        .vc_req(vc_req),
        .vc_out(vc_out),
        .out_ready(out_ready),
        .vc_grant(grant_baseline),
        .grant_out(out_baseline)
    );

    switch_allocator_experiment experiment (
        .clk(clk),
        .rst_n(rst_n),
        .vc_req(vc_req),
        .vc_out(vc_out),
        .out_ready(out_ready),
        .vc_grant(grant_experiment),
        .grant_out(out_experiment)
    );

    task automatic compare_outputs;
        begin
            if (grant_baseline !== grant_experiment ||
                out_baseline !== out_experiment) begin

                errors = errors + 1;

                $display(
                    "FAIL cycle=%0d baseline=%b experiment=%b",
                    cycle, grant_baseline, grant_experiment
                );
            end
        end
    endtask

    initial begin
        vc_req = '0;
        vc_out = '0;
        out_ready = '0;

        #2;
        clk = 1;
        #2;
        clk = 0;
        rst_n = 1;

        for (cycle = 0; cycle < TEST_CYCLES; cycle = cycle + 1) begin

            vc_req = $urandom;
            out_ready = $urandom;

            for (int i = 0; i < NUM_REQ; i++) begin
                vc_out[i] = $urandom_range(0, 7);
            end

            #2;
            compare_outputs();

            clk = 1;
            #2;
            compare_outputs();

            clk = 0;
            #2;
        end

        $display("-----------------------------");
        $display("Cycles tested: %0d", TEST_CYCLES);
        $display("Output comparisons: %0d", TEST_CYCLES * 2);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("PASS: Differential simulation");
        else
            $fatal(1, "FAIL: Allocators differ");

        $finish;
    end

endmodule
