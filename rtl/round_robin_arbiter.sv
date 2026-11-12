`timescale 1ns/1ps

module round_robin_arbiter #(
    parameter NUM_REQ = 5,
    parameter PTR_WIDTH = (NUM_REQ <= 1) ? 1 : $clog2(NUM_REQ)
)(
    input  logic clk,
    input  logic rst_n,

    input  logic [NUM_REQ-1:0] req,
    input  logic grant_ready,

    output logic [NUM_REQ-1:0] grant,
    output logic grant_valid,
    output logic [PTR_WIDTH-1:0] grant_idx
);

    logic [PTR_WIDTH-1:0] rr_ptr;

    integer offset;
    integer idx;

    // Combinational grant selection
    always_comb begin
        grant = '0;
        grant_valid = 1'b0;
        grant_idx = '0;

        for (offset = 0; offset < NUM_REQ; offset = offset + 1) begin

            idx = rr_ptr + offset;

            if (idx >= NUM_REQ)
                idx = idx - NUM_REQ;

            if (!grant_valid && req[idx]) begin
                grant[idx] = 1'b1;
                grant_valid = 1'b1;
                grant_idx = idx;
            end

        end
    end

    // Update pointer after an accepted grant
    always_ff @(posedge clk) begin
        if (!rst_n)
            rr_ptr <= '0;

        else if (grant_valid && grant_ready) begin
            if (grant_idx == NUM_REQ - 1)
                rr_ptr <= '0;
            else
                rr_ptr <= grant_idx + 1'b1;
        end
    end

endmodule
