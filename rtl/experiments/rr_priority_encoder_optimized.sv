module rr_priority_encoder_optimized #(
    parameter NUM_PORTS = 5,
    parameter PTR_WIDTH =
        (NUM_PORTS <= 1) ? 1 : $clog2(NUM_PORTS)
)(
    input  logic [NUM_PORTS-1:0] req,
    input  logic [PTR_WIDTH-1:0] priority_ptr,

    output logic grant_valid,
    output logic [PTR_WIDTH-1:0] grant_index
);

    logic [NUM_PORTS-1:0] high_priority_req;
    logic [NUM_PORTS-1:0] selected_req;

    integer i;

    // Requests at or above the starting pointer
    always_comb begin
        high_priority_req = '0;

        for (int k = 0; k < NUM_PORTS; k++) begin
            if (k >= priority_ptr)
                high_priority_req[k] = req[k];
        end
    end

    // Wrap to lower indices only when necessary
    always_comb begin
        if (|high_priority_req)
            selected_req = high_priority_req;
        else
            selected_req = req;
    end

    // Fixed-index priority encoder
    always_comb begin
        grant_valid = 1'b0;
        grant_index = '0;

        for (int k = 0; k < NUM_PORTS; k++) begin
            if (!grant_valid && selected_req[k]) begin
                grant_valid = 1'b1;
                grant_index = k;
            end
        end
    end

endmodule
