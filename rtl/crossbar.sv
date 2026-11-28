`timescale 1ns/1ps

module crossbar #(
    parameter DATA_WIDTH = 32,
    parameter NUM_PORTS  = 5,
    parameter NUM_VCS    = 2,
    parameter NUM_REQ    = NUM_PORTS * NUM_VCS
)(
    input  logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,
    input  logic [NUM_REQ-1:0] vc_grant,
    input  logic [NUM_REQ-1:0][2:0] grant_out,

    output logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data,
    output logic [NUM_PORTS-1:0] out_valid
);

    genvar p;

    generate
        for (p = 0; p < NUM_PORTS; p = p + 1) begin : GEN_OUTPUT

            integer i;

            always @(*) begin
                out_data[p]  = '0;
                out_valid[p] = 1'b0;

                // Highest-index requester has priority.
                for (i = 0; i < NUM_REQ; i = i + 1) begin
                    if (vc_grant[i] && (grant_out[i] == p)) begin
                        out_data[p]  = vc_data[i];
                        out_valid[p] = 1'b1;
                    end
                end
            end

        end
    endgenerate

endmodule
