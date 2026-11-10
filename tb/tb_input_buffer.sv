module tb_input_buffer;

    parameter DATA_WIDTH = 32;
    parameter DEPTH = 4;

    logic clk, rst_n;

    logic in_valid, in_vc;
    logic [DATA_WIDTH-1:0] in_data;
    logic in_ready;

    logic out_vc, out_ready;
    logic out_valid;
    logic [DATA_WIDTH-1:0] out_data;

    logic vc0_full, vc1_full;
    logic vc0_empty, vc1_empty;

    logic [$clog2(DEPTH+1)-1:0] vc0_count, vc1_count;

    integer errors = 0;

    input_buffer #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .in_valid(in_valid),
        .in_vc(in_vc),
        .in_data(in_data),
        .in_ready(in_ready),
        .out_vc(out_vc),
        .out_ready(out_ready),
        .out_valid(out_valid),
        .out_data(out_data),
        .vc0_full(vc0_full),
        .vc1_full(vc1_full),
        .vc0_empty(vc0_empty),
        .vc1_empty(vc1_empty),
        .vc0_count(vc0_count),
        .vc1_count(vc1_count)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic write_vc(
        input logic vc,
        input logic [DATA_WIDTH-1:0] data
    );
        begin
            @(negedge clk);
            in_vc = vc;
            in_data = data;
            in_valid = 1;
            #1;

            if (!in_ready) begin
                $display("ERROR: VC%0d not ready for write", vc);
                errors = errors + 1;
            end

            @(posedge clk);
            #1;
            in_valid = 0;
        end
    endtask

    task automatic read_vc(
        input logic vc,
        input logic [DATA_WIDTH-1:0] expected
    );
        begin
            @(negedge clk);
            out_vc = vc;
            out_ready = 0;
            #1;

            if (!out_valid) begin
                $display("ERROR: VC%0d has no valid data", vc);
                errors = errors + 1;
            end
            else if (out_data !== expected) begin
                $display(
                    "ERROR: VC%0d expected=%h actual=%h",
                    vc, expected, out_data
                );
                errors = errors + 1;
            end

            out_ready = 1;
            @(posedge clk);
            #1;
            out_ready = 0;
        end
    endtask

    initial begin
        $dumpfile("sim/input_buffer.vcd");
        $dumpvars(0, tb_input_buffer);

        rst_n = 0;
        in_valid = 0;
        in_vc = 0;
        in_data = 0;
        out_vc = 0;
        out_ready = 0;

        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        // Test 1: Both VCs should start empty
        if (!vc0_empty || !vc1_empty) begin
            $display("ERROR: VCs should be empty after reset");
            errors = errors + 1;
        end

        // Test 2: Write different data into both VCs
        write_vc(0, 32'hAAAA);
        write_vc(1, 32'hBBBB);

        if (vc0_count != 1 || vc1_count != 1) begin
            $display("ERROR: Incorrect VC occupancy");
            errors = errors + 1;
        end

        // Test 3: Read and verify VC0
        read_vc(0, 32'hAAAA);

        // Test 4: Read and verify VC1
        read_vc(1, 32'hBBBB);

        // Test 5: Simultaneous read from VC1 and write to VC0
        write_vc(1, 32'hCCCC);
        write_vc(0, 32'hDDDD);

        @(negedge clk);
        in_valid = 1;
        in_vc = 0;
        in_data = 32'hEEEE;

        out_vc = 1;
        out_ready = 1;
        #1;

        if (!in_ready || !out_valid || out_data !== 32'hCCCC) begin
            $display("ERROR: Simultaneous VC operation failed");
            errors = errors + 1;
        end

        @(posedge clk);
        #1;
        in_valid = 0;
        out_ready = 0;

        // Verify remaining data and order
        read_vc(0, 32'hDDDD);
        read_vc(0, 32'hEEEE);

        if (vc0_count != 0 || vc1_count != 0) begin
            $display("ERROR: FIFOs should be empty");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("\n========== INPUT BUFFER TEST PASS ==========");
        else
            $display("\n========== INPUT BUFFER TEST FAIL: %0d errors ==========", errors);

        $finish;
    end

endmodule
