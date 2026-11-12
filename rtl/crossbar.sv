`timescale 1ns/1ps

module crossbar #(
    parameter DATA_WIDTH = 32,
    parameter NUM_PORTS  = 5,
    parameter NUM_VCS    = 2,
    parameter NUM_REQ    = NUM_PORTS * NUM_VCS
)(
    // Data at the head of each input virtual channel
    input  logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,

    // Allocation results from the switch allocator
    input  logic [NUM_REQ-1:0] vc_grant,
    input  logic [NUM_REQ-1:0][2:0] grant_out,

    // Data delivered to each physical output
    output logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data,
    output logic [NUM_PORTS-1:0] out_valid
);

    integer i;

    always @(*) begin
        // Default: no output is transmitting
        out_data  = '0;
        out_valid = '0;

        // Route every granted VC to its allocated output
        for (i = 0; i < NUM_REQ; i = i + 1) begin
            if (vc_grant[i] && (grant_out[i] < NUM_PORTS)) begin
                out_data[grant_out[i]]  = vc_data[i];
                out_valid[grant_out[i]] = 1'b1;
            end
        end
    end

endmodule
