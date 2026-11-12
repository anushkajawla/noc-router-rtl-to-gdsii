`timescale 1ns/1ps

module tb_crossbar_param;

    localparam DATA_WIDTH = 16;
    localparam NUM_PORTS  = 3;
    localparam NUM_VCS    = 2;
    localparam NUM_REQ    = NUM_PORTS * NUM_VCS;

    logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data;
    logic [NUM_REQ-1:0] vc_grant;
    logic [NUM_REQ-1:0][2:0] grant_out;

    logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data;
    logic [NUM_PORTS-1:0] out_valid;

    integer errors = 0;

    crossbar #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_PORTS(NUM_PORTS),
        .NUM_VCS(NUM_VCS)
    ) dut (
        .vc_data(vc_data),
        .vc_grant(vc_grant),
        .grant_out(grant_out),
        .out_data(out_data),
        .out_valid(out_valid)
    );

    initial begin
        vc_data = '0;
        vc_grant = '0;
        grant_out = '0;

        // Three simultaneous transfers:
        // requester 0 -> output 2
        // requester 3 -> output 0
        // requester 5 -> output 1

        vc_grant[0] = 1'b1;
        vc_data[0] = 16'hA001;
        grant_out[0] = 3'd2;

        vc_grant[3] = 1'b1;
        vc_data[3] = 16'hB003;
        grant_out[3] = 3'd0;

        vc_grant[5] = 1'b1;
        vc_data[5] = 16'hC005;
        grant_out[5] = 3'd1;

        #5;

        if (out_valid !== 3'b111) begin
            errors = errors + 1;
            $display("FAIL: Parameterized output-valid signals");
        end else
            $display("PASS: Parameterized output-valid signals");

        if (out_data[0] !== 16'hB003 ||
            out_data[1] !== 16'hC005 ||
            out_data[2] !== 16'hA001) begin
            errors = errors + 1;
            $display("FAIL: Parameterized data routing");
            $display("Observed: %h %h %h",
                     out_data[2], out_data[1], out_data[0]);
        end else
            $display("PASS: Parameterized data routing");

        $display("-----------------------------");
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("===== PARAMETER TEST PASS =====");
        else
            $display("===== PARAMETER TEST FAIL =====");

        $finish;
    end

endmodule
