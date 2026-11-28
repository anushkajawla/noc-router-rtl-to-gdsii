`timescale 1ns/1ps

module tb_crossbar_priority;

    localparam DATA_WIDTH = 32;
    localparam NUM_PORTS = 5;
    localparam NUM_VCS = 2;
    localparam NUM_REQ = NUM_PORTS * NUM_VCS;

    logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data;
    logic [NUM_REQ-1:0] vc_grant;
    logic [NUM_REQ-1:0][2:0] grant_out;

    logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data;
    logic [NUM_PORTS-1:0] out_valid;

    crossbar dut (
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

        // Two requesters target output 2.
        vc_grant[1] = 1'b1;
        grant_out[1] = 3'd2;
        vc_data[1] = 32'h11111111;

        vc_grant[7] = 1'b1;
        grant_out[7] = 3'd2;
        vc_data[7] = 32'h77777777;

        #5;

        if (out_valid[2] !== 1'b1 ||
            out_data[2] !== 32'h77777777) begin
            $display("FAIL: Highest-index requester priority");
            $fatal(1);
        end

        $display("PASS: Highest-index requester priority");

        // Remove higher-priority requester.
        vc_grant[7] = 1'b0;

        #5;

        if (out_valid[2] !== 1'b1 ||
            out_data[2] !== 32'h11111111) begin
            $display("FAIL: Lower requester fallback");
            $fatal(1);
        end

        $display("PASS: Lower requester fallback");
        $display("===== PRIORITY TEST PASS =====");

        $finish;
    end

endmodule
