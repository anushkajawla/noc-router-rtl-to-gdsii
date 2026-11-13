`timescale 1ns/1ps

module route_request_unit #(
    parameter DATA_WIDTH = 32,
    parameter NUM_PORTS  = 5,
    parameter NUM_VCS    = 2,
    parameter NUM_REQ    = NUM_PORTS * NUM_VCS
)(
    input logic [1:0] current_x,
    input logic [1:0] current_y,

    input logic [NUM_REQ-1:0] vc_valid,
    input logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,

    input logic [NUM_REQ-1:0] route_locked,
    input logic [NUM_REQ-1:0][2:0] locked_out,

    output logic [NUM_REQ-1:0] vc_req,
    output logic [NUM_REQ-1:0][2:0] vc_out
);

    localparam logic [1:0] HEADER = 2'b00;
    localparam logic [1:0] BODY   = 2'b01;
    localparam logic [1:0] TAIL   = 2'b10;
    localparam logic [1:0] SINGLE = 2'b11;

    logic [1:0] dest_x [NUM_REQ-1:0];
    logic [1:0] dest_y [NUM_REQ-1:0];
    logic [2:0] calculated_out [NUM_REQ-1:0];

    genvar g;
    generate
        for (g = 0; g < NUM_REQ; g = g + 1) begin : GEN_ROUTE

            assign dest_x[g] = vc_data[g][31:30];
            assign dest_y[g] = vc_data[g][29:28];

            routing_unit route_calc (
                .current_x(current_x),
                .current_y(current_y),
                .dest_x(dest_x[g]),
                .dest_y(dest_y[g]),
                .out_port(calculated_out[g])
            );

        end
    endgenerate

    // A single procedural block drives all request outputs.
    always @(*) begin : ROUTE_DECODE
        logic [DATA_WIDTH-1:0] flit;
        integer i;

        vc_req = '0;

        for (i = 0; i < NUM_REQ; i = i + 1) begin
            vc_out[i] = 3'd0;
            flit = vc_data[i];

            if (vc_valid[i]) begin
                case (flit[27:26])

                    HEADER, SINGLE: begin
                        vc_req[i] = 1'b1;
                        vc_out[i] = calculated_out[i];
                    end

                    BODY, TAIL: begin
                        if (route_locked[i]) begin
                            vc_req[i] = 1'b1;
                            vc_out[i] = locked_out[i];
                        end
                    end

                    default: begin
                        vc_req[i] = 1'b0;
                        vc_out[i] = 3'd0;
                    end

                endcase
            end
        end
    end

endmodule
