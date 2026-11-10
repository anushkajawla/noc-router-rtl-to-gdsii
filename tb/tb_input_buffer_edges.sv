module tb_input_buffer_edges;

    logic clk = 0;
    logic rst_n;

    logic in_valid, in_vc;
    logic [31:0] in_data;
    logic in_ready;

    logic out_vc, out_ready;
    logic out_valid;
    logic [31:0] out_data;

    logic vc0_full, vc1_full;
    logic vc0_empty, vc1_empty;
    logic [2:0] vc0_count, vc1_count;

    integer errors = 0;

    input_buffer #(
        .DATA_WIDTH(32),
        .DEPTH(4)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .in_valid(in_valid), .in_vc(in_vc),
        .in_data(in_data), .in_ready(in_ready),
        .out_vc(out_vc), .out_ready(out_ready),
        .out_valid(out_valid), .out_data(out_data),
        .vc0_full(vc0_full), .vc1_full(vc1_full),
        .vc0_empty(vc0_empty), .vc1_empty(vc1_empty),
        .vc0_count(vc0_count), .vc1_count(vc1_count)
    );

    always #5 clk = ~clk;

    task automatic send(
        input logic vc,
        input logic [31:0] data,
        input logic expected_ready
    );
        begin
            @(negedge clk);
            in_vc = vc;
            in_data = data;
            in_valid = 1;
            #1;

            if (in_ready !== expected_ready) begin
                $display("ERROR: VC%0d ready mismatch", vc);
                errors = errors + 1;
            end

            @(posedge clk);
            #1;
            in_valid = 0;
        end
    endtask

    task automatic receive(
        input logic vc,
        input logic expected_valid,
        input logic [31:0] expected_data
    );
        begin
            @(negedge clk);
            out_vc = vc;
            out_ready = 1;
            #1;

            if (out_valid !== expected_valid) begin
                $display("ERROR: VC%0d valid mismatch", vc);
                errors = errors + 1;
            end

            if (expected_valid && out_data !== expected_data) begin
                $display("ERROR: VC%0d data mismatch", vc);
                errors = errors + 1;
            end

            @(posedge clk);
            #1;
            out_ready = 0;
        end
    endtask

    initial begin
        rst_n = 0;
        in_valid = 0;
        in_vc = 0;
        in_data = 0;
        out_vc = 0;
        out_ready = 0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Test 1: Fill VC0 completely
        send(0, 32'h10, 1);
        send(0, 32'h20, 1);
        send(0, 32'h30, 1);
        send(0, 32'h40, 1);

        if (!vc0_full || vc0_count != 4) begin
            $display("ERROR: VC0 full condition failed");
            errors = errors + 1;
        end

        // Test 2: Reject write to full VC0
        send(0, 32'h50, 0);

        if (vc0_count != 4) begin
            $display("ERROR: VC0 count changed while full");
            errors = errors + 1;
        end

        // VC1 must still accept data
        send(1, 32'hAA, 1);

        // Test 3: Read VC0 in correct order
        receive(0, 1, 32'h10);
        receive(0, 1, 32'h20);
        receive(0, 1, 32'h30);
        receive(0, 1, 32'h40);

        // Test 4: Read VC1
        receive(1, 1, 32'hAA);

        // Test 5: Empty VC must not produce valid data
        receive(0, 0, 32'h0);
        receive(1, 0, 32'h0);

        if (vc0_count != 0 || vc1_count != 0) begin
            $display("ERROR: Empty VC count mismatch");
            errors = errors + 1;
        end

        // Test 6: Reset while both VCs contain data
        send(0, 32'h11, 1);
        send(1, 32'h22, 1);

        @(negedge clk);
        rst_n = 0;

        repeat (2) @(posedge clk);
        #1;

        if (vc0_count != 0 || vc1_count != 0 ||
            !vc0_empty || !vc1_empty) begin
            $display("ERROR: Reset did not clear both VCs");
            errors = errors + 1;
        end

        @(negedge clk);
        rst_n = 1;

        if (errors == 0)
            $display("\n========== INPUT BUFFER EDGE TEST PASS ==========");
        else
            $display("\n========== INPUT BUFFER EDGE TEST FAIL: %0d errors ==========", errors);

        $finish;
    end

endmodule
