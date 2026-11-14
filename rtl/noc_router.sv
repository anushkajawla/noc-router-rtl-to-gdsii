`timescale 1ns/1ps

module noc_router #(
    parameter DATA_WIDTH = 32,
    parameter NUM_PORTS  = 5,
    parameter DEPTH      = 4,
    parameter NUM_VCS    = 2,
    parameter NUM_REQ    = NUM_PORTS * NUM_VCS
)(
    input  logic clk,
    input  logic rst_n,

    input  logic [1:0] current_x,
    input  logic [1:0] current_y,

    input  logic [NUM_PORTS-1:0] in_valid,
    input  logic [NUM_PORTS-1:0] in_vc,
    input  logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] in_data,
    output logic [NUM_PORTS-1:0] in_ready,

    input  logic [NUM_PORTS-1:0] out_ready,
    output logic [NUM_PORTS-1:0] out_valid,
    output logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data
);

    // ------------------------------------------------
    // 1. Signals connecting the input buffers
    // ------------------------------------------------

    logic [NUM_REQ-1:0] vc_valid;
    logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data;

    logic [NUM_PORTS-1:0] buffer_pop;
    logic [NUM_PORTS-1:0] buffer_pop_vc;

    // ------------------------------------------------
    // 2. Signals connecting routing and arbitration
    // ------------------------------------------------

    logic [NUM_REQ-1:0] route_vc_req;
    logic [NUM_REQ-1:0][2:0] route_vc_out;

    logic [NUM_REQ-1:0] vc_grant;
    logic [NUM_REQ-1:0][2:0] grant_out;

    // The allocator uses an unpacked destination array.
    // The routing unit produces a packed destination array.
    logic [2:0] allocator_vc_out [NUM_REQ-1:0];

    // Route reservation state and allocator request protection.
    logic [NUM_REQ-1:0] route_locked;
    logic [NUM_REQ-1:0][2:0] locked_out;
    logic [NUM_REQ-1:0] request_allowed;
    logic [NUM_REQ-1:0] allocator_vc_req;

    // ------------------------------------------------
    // 3. Instantiate one dual-VC input buffer per port
    // ------------------------------------------------

    genvar p;
    generate
        for (p = 0; p < NUM_PORTS; p = p + 1) begin : GEN_INPUT_BUFFERS

            input_buffer #(
                .DATA_WIDTH(DATA_WIDTH),
                .DEPTH(DEPTH)
            ) input_buffer_inst (
                .clk(clk),
                .rst_n(rst_n),

                .in_valid(in_valid[p]),
                .in_vc(in_vc[p]),
                .in_data(in_data[p]),
                .in_ready(in_ready[p]),

                .out_vc(buffer_pop_vc[p]),
                .out_ready(buffer_pop[p]),
                .out_valid(),
                .out_data(),

                .vc0_full(),
                .vc1_full(),
                .vc0_empty(),
                .vc1_empty(),
                .vc0_count(),
                .vc1_count(),

                .vc0_valid(vc_valid[p*NUM_VCS]),
                .vc1_valid(vc_valid[p*NUM_VCS+1]),

                .vc0_data(vc_data[p*NUM_VCS]),
                .vc1_data(vc_data[p*NUM_VCS+1])
            );

        end
    endgenerate

    // ------------------------------------------------
    // 4. Generate an output-direction request per VC
    // ------------------------------------------------

    route_request_unit #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_PORTS(NUM_PORTS),
        .NUM_VCS(NUM_VCS),
        .NUM_REQ(NUM_REQ)
    ) route_request_inst (
        .current_x(current_x),
        .current_y(current_y),

        .vc_valid(vc_valid),
        .vc_data(vc_data),

        .route_locked(route_locked),
        .locked_out(locked_out),

        .vc_req(route_vc_req),
        .vc_out(route_vc_out)
    );

    // ------------------------------------------------
    // 5. Track packet routes and protect reserved outputs
    // ------------------------------------------------

    route_reservation #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_PORTS(NUM_PORTS),
        .NUM_VCS(NUM_VCS),
        .NUM_REQ(NUM_REQ)
    ) route_reservation_inst (
        .clk(clk),
        .rst_n(rst_n),

        .vc_out(route_vc_out),
        .vc_data(vc_data),

        .vc_grant(vc_grant),
        .grant_out(grant_out),

        .route_locked(route_locked),
        .locked_out(locked_out),
        .request_allowed(request_allowed)
    );

    // Only requests targeting available outputs reach the allocator.
    assign allocator_vc_req = route_vc_req & request_allowed;

    // Adapt packed route destinations to the allocator's
    // unpacked input format.
    genvar i;
    generate
        for (i = 0; i < NUM_REQ; i = i + 1) begin : GEN_ROUTE_ADAPTER
            assign allocator_vc_out[i] = route_vc_out[i];
        end
    endgenerate

    // ------------------------------------------------
    // 6. Allocate each output to at most one requester
    // ------------------------------------------------

    switch_allocator #(
        .NUM_PORTS(NUM_PORTS),
        .NUM_VCS(NUM_VCS),
        .NUM_REQ(NUM_REQ)
    ) switch_allocator_inst (
        .clk(clk),
        .rst_n(rst_n),

        .vc_req(allocator_vc_req),
        .vc_out(allocator_vc_out),
        .out_ready(out_ready),

        .vc_grant(vc_grant),
        .grant_out(grant_out)
    );

    // ------------------------------------------------
    // 7. Pop the selected VC only when it is granted
    // ------------------------------------------------

    generate
        for (p = 0; p < NUM_PORTS; p = p + 1) begin : GEN_BUFFER_POP

            assign buffer_pop[p] =
                vc_grant[p*NUM_VCS] |
                vc_grant[p*NUM_VCS+1];

            // Select VC1 if its request was granted;
            // otherwise select VC0.
            assign buffer_pop_vc[p] =
                vc_grant[p*NUM_VCS+1];

        end
    endgenerate

    // ------------------------------------------------
    // 8. Crossbar: route granted flits to output ports
    // ------------------------------------------------

    crossbar #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_PORTS(NUM_PORTS),
        .NUM_VCS(NUM_VCS),
        .NUM_REQ(NUM_REQ)
    ) crossbar_inst (
        .vc_data(vc_data),
        .vc_grant(vc_grant),
        .grant_out(grant_out),
        .out_data(out_data),
        .out_valid(out_valid)
    );

endmodule
