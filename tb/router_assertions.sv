`timescale 1ns/1ps

module router_assertions #(
    parameter NUM_PORTS = 5,
    parameter NUM_VCS = 2,
    parameter NUM_REQ = NUM_PORTS * NUM_VCS,
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic rst_n,

    input logic [NUM_REQ-1:0] vc_valid,
    input logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data,
    input logic [NUM_REQ-1:0] vc_grant,
    input logic [NUM_REQ-1:0][2:0] grant_out,

    input logic [NUM_REQ-1:0] route_locked,
    input logic [NUM_REQ-1:0][2:0] locked_out,

    input logic [NUM_PORTS-1:0] out_ready,
    input logic [NUM_PORTS-1:0] out_valid,
    input logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data
);

    integer checks = 0;
    integer errors = 0;

    integer i, j, p, o;
    integer input_grants;
    integer output_grants;

    always @(posedge clk) begin
        if (rst_n) begin

            // A1: Granted VC must contain valid data.
            for (i = 0; i < NUM_REQ; i = i + 1) begin
                if (vc_grant[i]) begin
                    checks = checks + 1;

                    if (vc_valid[i] !== 1'b1) begin
                        $display("ASSERT FAIL A1: Invalid VC grant %0d", i);
                        errors = errors + 1;
                    end
                end
            end

            // A2: At most one VC per physical input.
            for (p = 0; p < NUM_PORTS; p = p + 1) begin
                input_grants = 0;

                for (i = 0; i < NUM_VCS; i = i + 1)
                    if (vc_grant[p*NUM_VCS+i])
                        input_grants = input_grants + 1;

                checks = checks + 1;

                if (input_grants > 1) begin
                    $display("ASSERT FAIL A2: Multiple grants input %0d", p);
                    errors = errors + 1;
                end
            end

            // A3: At most one requester per output.
            for (o = 0; o < NUM_PORTS; o = o + 1) begin
                output_grants = 0;

                for (i = 0; i < NUM_REQ; i = i + 1)
                    if (vc_grant[i] && grant_out[i] == o)
                        output_grants = output_grants + 1;

                checks = checks + 1;

                if (output_grants > 1) begin
                    $display("ASSERT FAIL A3: Multiple grants output %0d", o);
                    errors = errors + 1;
                end
            end

            // A4: A grant requires output readiness.
            for (i = 0; i < NUM_REQ; i = i + 1) begin
                if (vc_grant[i]) begin
                    checks = checks + 1;

                    if (grant_out[i] >= NUM_PORTS ||
                        out_ready[grant_out[i]] !== 1'b1) begin
                        $display("ASSERT FAIL A4: Grant during backpressure");
                        errors = errors + 1;
                    end
                end
            end

            // A5: Another VC cannot steal a reserved output.
            for (i = 0; i < NUM_REQ; i = i + 1) begin
                for (j = 0; j < NUM_REQ; j = j + 1) begin
                    if (i != j && vc_grant[i] && route_locked[j] &&
                        grant_out[i] == locked_out[j]) begin

                        $display(
                            "ASSERT FAIL A5: VC %0d stole VC %0d output",
                            i, j
                        );
                        errors = errors + 1;
                    end

                    checks = checks + 1;
                end
            end

            // A6: Granted data must appear on the correct output.
            for (i = 0; i < NUM_REQ; i = i + 1) begin
                if (vc_grant[i] && grant_out[i] < NUM_PORTS) begin
                    checks = checks + 1;

                    if (out_valid[grant_out[i]] !== 1'b1 ||
                        out_data[grant_out[i]] !== vc_data[i]) begin

                        $display(
                            "ASSERT FAIL A6: Crossbar mismatch VC %0d",
                            i
                        );
                        errors = errors + 1;
                    end
                end
            end

        end
    end

    final begin
        $display("----------------------------------------");
        $display("ROUTER ASSERTION SUMMARY");
        $display("Checks: %0d", checks);
        $display("Errors: %0d", errors);
        $display("----------------------------------------");
    end

endmodule
