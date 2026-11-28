module rr_priority_encoder #(
    parameter NUM_PORTS = 5,
    parameter PTR_WIDTH =
        (NUM_PORTS <= 1) ? 1 : $clog2(NUM_PORTS)
)(
    input  logic [NUM_PORTS-1:0] req,
    input  logic [PTR_WIDTH-1:0] priority_ptr,

    output logic grant_valid,
    output logic [PTR_WIDTH-1:0] grant_index
);

    integer step;
    integer index;

    always_comb begin
        grant_valid = 1'b0;
        grant_index = '0;
        index = 0;

        for (step = 0; step < NUM_PORTS; step++) begin

            index = priority_ptr + step;

            if (index >= NUM_PORTS)
                index = index - NUM_PORTS;

            if (!grant_valid && req[index]) begin
                grant_valid = 1'b1;
                grant_index = index;
            end
        end
    end

endmodule
