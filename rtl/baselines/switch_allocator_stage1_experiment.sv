`timescale 1ns/1ps

module switch_allocator #(
    parameter NUM_PORTS = 5,
    parameter NUM_VCS = 2,
    parameter NUM_REQ = NUM_PORTS * NUM_VCS,

    parameter PORT_PTR_WIDTH =
        (NUM_PORTS <= 1) ? 1 : $clog2(NUM_PORTS),

    parameter VC_PTR_WIDTH =
        (NUM_VCS <= 1) ? 1 : $clog2(NUM_VCS)
)(
    input  logic clk,
    input  logic rst_n,

    input  logic [NUM_REQ-1:0] vc_req,
    input  logic [NUM_REQ-1:0][2:0] vc_out,
    input  logic [NUM_PORTS-1:0] out_ready,

    output logic [NUM_REQ-1:0] vc_grant,
    output logic [NUM_REQ-1:0][2:0] grant_out
);

    // Fairness pointers
    logic [VC_PTR_WIDTH-1:0] input_vc_ptr [NUM_PORTS-1:0];

    logic [PORT_PTR_WIDTH-1:0] output_input_ptr
        [NUM_PORTS-1:0];

    logic [PORT_PTR_WIDTH-1:0] output_sched_ptr;

    // One candidate VC per physical input
    logic [NUM_PORTS-1:0] candidate_valid;
    logic [2:0] candidate_out [NUM_PORTS-1:0];
    logic [VC_PTR_WIDTH-1:0] candidate_vc [NUM_PORTS-1:0];

    // Final winner information
    logic [NUM_PORTS-1:0] winner_valid;
    logic [PORT_PTR_WIDTH-1:0] winner_input [NUM_PORTS-1:0];
    logic [VC_PTR_WIDTH-1:0] winner_vc [NUM_PORTS-1:0];

    logic [NUM_PORTS-1:0] input_used;


    // =================================================
    // Combinational allocation
    // =================================================

    always_comb begin
        integer i, v, o, step, idx;
        integer vc_index, output_index, input_index;

        // Defaults for combinational temporary variables
        i = 0;
        v = 0;
        o = 0;
        step = 0;
        idx = 0;
        vc_index = 0;
        output_index = 0;
        input_index = 0;

        vc_grant = '0;
        input_used = '0;

        for (i = 0; i < NUM_PORTS; i = i + 1) begin
            candidate_valid[i] = 1'b0;
            candidate_out[i] = '0;
            candidate_vc[i] = '0;

            winner_valid[i] = 1'b0;
            winner_input[i] = '0;
            winner_vc[i] = '0;
        end


        grant_out = '0;
        // Stage 1: Select one eligible VC per input.
        if (NUM_VCS == 2) begin
            for (i = 0; i < NUM_PORTS; i = i + 1) begin
                // First evaluate each VC independently.
                // Both request and destination readiness must be valid.
                if (input_vc_ptr[i] == 0) begin
                    idx = i * NUM_VCS;

                    if (vc_req[idx] &&
                        vc_out[idx] < NUM_PORTS &&
                        out_ready[vc_out[idx]]) begin
                        candidate_valid[i] = 1'b1;
                        candidate_out[i] = vc_out[idx];
                        candidate_vc[i] = 0;
                    end

                    idx = i * NUM_VCS + 1;

                    if (!candidate_valid[i] &&
                        vc_req[idx] &&
                        vc_out[idx] < NUM_PORTS &&
                        out_ready[vc_out[idx]]) begin
                        candidate_valid[i] = 1'b1;
                        candidate_out[i] = vc_out[idx];
                        candidate_vc[i] = 1;
                    end
                end
                else begin
                    idx = i * NUM_VCS + 1;

                    if (vc_req[idx] &&
                        vc_out[idx] < NUM_PORTS &&
                        out_ready[vc_out[idx]]) begin
                        candidate_valid[i] = 1'b1;
                        candidate_out[i] = vc_out[idx];
                        candidate_vc[i] = 1;
                    end

                    idx = i * NUM_VCS;

                    if (!candidate_valid[i] &&
                        vc_req[idx] &&
                        vc_out[idx] < NUM_PORTS &&
                        out_ready[vc_out[idx]]) begin
                        candidate_valid[i] = 1'b1;
                        candidate_out[i] = vc_out[idx];
                        candidate_vc[i] = 0;
                    end
                end
            end
        end
        else begin
            // Preserve generic behavior for other VC counts.
            for (i = 0; i < NUM_PORTS; i = i + 1) begin
                for (v = 0; v < NUM_VCS; v = v + 1) begin
                    vc_index = input_vc_ptr[i] + v;

                    if (vc_index >= NUM_VCS)
                        vc_index = vc_index - NUM_VCS;

                    idx = i * NUM_VCS + vc_index;

                    if (!candidate_valid[i] && vc_req[idx]) begin
                        if (vc_out[idx] < NUM_PORTS) begin
                            if (out_ready[vc_out[idx]]) begin
                                candidate_valid[i] = 1'b1;
                                candidate_out[i] = vc_out[idx];
                                candidate_vc[i] = vc_index;
                            end
                        end
                    end
                end
            end
        end

        // Stage 2: Consider outputs in rotating order.
        // Each output selects one unused requesting input.
        for (step = 0; step < NUM_PORTS; step = step + 1) begin

            output_index = output_sched_ptr + step;

            if (output_index >= NUM_PORTS)
                output_index = output_index - NUM_PORTS;

            o = output_index;

            if (out_ready[o]) begin

                for (i = 0; i < NUM_PORTS; i = i + 1) begin

                    input_index = output_input_ptr[o] + i;

                    if (input_index >= NUM_PORTS)
                        input_index = input_index - NUM_PORTS;

                    if (!winner_valid[o] &&
                        candidate_valid[input_index] &&
                        candidate_out[input_index] == o &&
                        !input_used[input_index]) begin

                        winner_valid[o] = 1'b1;
                        winner_input[o] = input_index;
                        winner_vc[o] =
                            candidate_vc[input_index];

                        input_used[input_index] = 1'b1;

                    end
                end
            end
        end

        // Generate final VC grants.
        for (o = 0; o < NUM_PORTS; o = o + 1) begin

            if (winner_valid[o]) begin

                idx = winner_input[o] * NUM_VCS +
                      winner_vc[o];

                vc_grant[idx] = 1'b1;
                grant_out[idx] = o;

            end
        end
    end

    // =================================================
    // Sequential fairness pointer updates
    // =================================================

    always_ff @(posedge clk) begin
        integer i, o;
        if (!rst_n) begin

            output_sched_ptr <= '0;

            for (i = 0; i < NUM_PORTS; i = i + 1) begin
                input_vc_ptr[i] <= '0;
                output_input_ptr[i] <= '0;
            end

        end
        else begin

            // Advance scheduling priority only if a grant occurred.
            if (|vc_grant) begin
                output_sched_ptr <=
                    (output_sched_ptr == NUM_PORTS - 1)
                    ? '0 : output_sched_ptr + 1'b1;
            end
            // Advance pointers only for successful grants.
            for (o = 0; o < NUM_PORTS; o = o + 1) begin

                if (winner_valid[o]) begin

                    // Next input gets first preference
                    output_input_ptr[o] <=
                        (winner_input[o] == NUM_PORTS - 1)
                        ? '0 : winner_input[o] + 1'b1;

                    // Next VC gets first preference
                    input_vc_ptr[winner_input[o]] <=
                        (winner_vc[o] == NUM_VCS - 1)
                        ? '0 : winner_vc[o] + 1'b1;

                end
            end
        end
    end

endmodule
