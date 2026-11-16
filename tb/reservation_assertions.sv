`timescale 1ns/1ps

module reservation_assertions #(
    parameter NUM_PORTS = 5,
    parameter NUM_VCS = 2,
    parameter NUM_REQ = NUM_PORTS * NUM_VCS,
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic rst_n,

    input logic [NUM_REQ-1:0] vc_grant,
    input logic [NUM_REQ-1:0][2:0] grant_out,
    input logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,

    input logic [NUM_REQ-1:0] route_locked,
    input logic [NUM_REQ-1:0][2:0] locked_out
);

    localparam HEADER = 2'b00;
    localparam TAIL   = 2'b10;

    integer checks = 0;
    integer errors = 0;
    integer header_events = 0;
    integer tail_events = 0;

    logic [NUM_REQ-1:0] expected_locked;
    logic [NUM_REQ-1:0][2:0] expected_out;
    logic expected_valid = 0;

    integer i;
    logic [1:0] flit_type;

    // At each rising edge, compare the current reservation state
    // against the state predicted from the preceding rising edge.
    // Then predict the state that will exist after this edge.
    always @(posedge clk) begin
        if (!rst_n) begin
            expected_locked = '0;
            expected_out = '0;
            expected_valid = 1'b1;
        end
        else begin
            if (expected_valid) begin
                for (i = 0; i < NUM_REQ; i = i + 1) begin
                    checks = checks + 1;

                    if (route_locked[i] !== expected_locked[i] ||
                        locked_out[i] !== expected_out[i]) begin
                        $display(
                            "ASSERT FAIL R1: Reservation state mismatch VC %0d",
                            i
                        );
                        errors = errors + 1;
                    end
                end
            end

            for (i = 0; i < NUM_REQ; i = i + 1) begin
                if (vc_grant[i] === 1'b1) begin
                    flit_type = (vc_data[i] >> 26) & 2'b11;

                    if (flit_type == HEADER &&
                        !expected_locked[i]) begin

                        expected_locked[i] = 1'b1;
                        expected_out[i] = grant_out[i];
                        header_events = header_events + 1;
                    end
                    else if (flit_type == TAIL &&
                             expected_locked[i] &&
                             grant_out[i] == expected_out[i]) begin

                        expected_locked[i] = 1'b0;
                        expected_out[i] = '0;
                        tail_events = tail_events + 1;
                    end
                end
            end
        end
    end

    final begin
        $display("----------------------------------------");
        $display("RESERVATION ASSERTION SUMMARY");
        $display("Checks: %0d", checks);
        $display("Headers observed: %0d", header_events);
        $display("Tails observed: %0d", tail_events);
        $display("Errors: %0d", errors);
        $display("----------------------------------------");
    end

endmodule
