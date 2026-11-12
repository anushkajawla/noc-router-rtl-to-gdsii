`timescale 1ns/1ps

module tb_crossbar;

    localparam DATA_WIDTH = 32;
    localparam NUM_PORTS  = 5;
    localparam NUM_VCS    = 2;
    localparam NUM_REQ    = NUM_PORTS * NUM_VCS;

    logic [NUM_REQ-1:0][DATA_WIDTH-1:0] vc_data;
    logic [NUM_REQ-1:0] vc_grant;
    logic [NUM_REQ-1:0][2:0] grant_out;

    logic [NUM_PORTS-1:0][DATA_WIDTH-1:0] out_data;
    logic [NUM_PORTS-1:0] out_valid;

    integer tests = 0;
    integer errors = 0;
    integer requester;
    integer output_port;
    integer k;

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

    task automatic check_output(
        input integer port,
        input logic expected_valid,
        input logic [DATA_WIDTH-1:0] expected_data,
        input string test_name
    );
        begin
            tests = tests + 1;
            if (out_valid[port] !== expected_valid ||
                out_data[port] !== expected_data) begin
                errors = errors + 1;
                $display("FAIL: %s | port=%0d valid=%b data=%h expected_valid=%b expected_data=%h",
                         test_name, port, out_valid[port],
                         out_data[port], expected_valid, expected_data);
            end else begin
                $display("PASS: %s | port=%0d", test_name, port);
            end
        end
    endtask

    initial begin
        vc_data  = '0;
        vc_grant = '0;
        grant_out = '0;

        #5;

        // Test 1: Idle behavior
        for (output_port = 0; output_port < NUM_PORTS; output_port = output_port + 1)
            check_output(output_port, 1'b0, '0, "Idle");

        // Test 2: Every requester to every output
        for (requester = 0; requester < NUM_REQ; requester = requester + 1) begin
            for (output_port = 0; output_port < NUM_PORTS; output_port = output_port + 1) begin
                vc_grant = '0;
                vc_data[requester] = 32'hA5000000 + requester * 256 + output_port;
                grant_out[requester] = output_port;
                vc_grant[requester] = 1'b1;

                #2;

                for (k = 0; k < NUM_PORTS; k = k + 1) begin
                    if (k == output_port)
                        check_output(k, 1'b1, vc_data[requester], "Individual routing");
                    else
                        check_output(k, 1'b0, '0, "Unselected output");
                end
            end
        end

        // Test 3: Simultaneous transfers to five distinct outputs
        vc_grant = '0;
        for (requester = 0; requester < NUM_PORTS; requester = requester + 1) begin
            vc_grant[requester] = 1'b1;
            vc_data[requester] = 32'hB0000000 + requester;
            grant_out[requester] = requester;
        end

        #2;

        for (output_port = 0; output_port < NUM_PORTS; output_port = output_port + 1)
            check_output(output_port, 1'b1,
                         32'hB0000000 + output_port,
                         "Simultaneous transfer");

        // Test 4: Invalid destination must be ignored
        vc_grant = '0;
        vc_grant[0] = 1'b1;
        vc_data[0] = 32'hDEADBEEF;
        grant_out[0] = 3'd7;

        #2;

        for (output_port = 0; output_port < NUM_PORTS; output_port = output_port + 1)
            check_output(output_port, 1'b0, '0, "Invalid destination");

        // Summary
        $display("----------------------------------------");
        $display("Total checks: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("========== CROSSBAR TEST PASS ==========");
        else
            $display("========== CROSSBAR TEST FAIL ==========");

        $finish;
    end

endmodule
