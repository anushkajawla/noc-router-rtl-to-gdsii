`timescale 1ns/1ps

module route_reservation #(
    parameter DATA_WIDTH = 32,
    parameter NUM_PORTS  = 5,
    parameter NUM_VCS    = 2,
    parameter NUM_REQ    = NUM_PORTS * NUM_VCS
)(
    input logic clk,
    input logic rst_n,

    // Requested output for each input virtual channel
    input logic [NUM_REQ-1:0][2:0] vc_out,

    // Flit currently at the head of each input VC
    input logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,

    // Successful transfers from the switch allocator
    input logic [NUM_REQ-1:0] vc_grant,
    input logic [NUM_REQ-1:0][2:0] grant_out,

    // Reservation state fed back to the routing unit
    output logic [NUM_REQ-1:0] route_locked,
    output logic [NUM_REQ-1:0][2:0] locked_out,

    // Prevent other VCs from requesting a reserved output
    output logic [NUM_REQ-1:0] request_allowed
);

    localparam HEADER = 2'b00;
    localparam BODY   = 2'b01;
    localparam TAIL   = 2'b10;
    localparam SINGLE = 2'b11;

    integer comb_i;
    integer comb_j;
    integer seq_i;

    // Combinational ownership protection.
    // The owner remains allowed to use its own reserved output.
    always_comb begin
        request_allowed = '1;

        for (comb_i = 0; comb_i < NUM_REQ; comb_i = comb_i + 1) begin
            for (comb_j = 0; comb_j < NUM_REQ; comb_j = comb_j + 1) begin
                if ((comb_i != comb_j) &&
                    route_locked[comb_j] &&
                    (vc_out[comb_i] == locked_out[comb_j])) begin
                    request_allowed[comb_i] = 1'b0;
                end
            end
        end
    end

    // Allocate on a successful header transfer.
    // Release only on a successful tail transfer.
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            route_locked <= '0;
            locked_out   <= '0;
        end
        else begin
            for (seq_i = 0; seq_i < NUM_REQ; seq_i = seq_i + 1) begin

                if (vc_grant[seq_i]) begin

                    // Header: reserve the granted output.
                    if ((((vc_data[seq_i] >> 26) & 2'b11) == HEADER) &&
                        !route_locked[seq_i]) begin

                        route_locked[seq_i] <= 1'b1;
                        locked_out[seq_i]   <= grant_out[seq_i];

                    end

                    // Tail: release the output after transfer.
                    else if ((((vc_data[seq_i] >> 26) & 2'b11) == TAIL) &&
                             route_locked[seq_i] &&
                             (grant_out[seq_i] == locked_out[seq_i])) begin

                        route_locked[seq_i] <= 1'b0;
                        locked_out[seq_i]   <= '0;

                    end
                end
            end
        end
    end

endmodule
