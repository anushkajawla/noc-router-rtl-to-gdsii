module tb_fifo;

    parameter DATA_WIDTH = 32;
    parameter DEPTH = 4;

    logic clk;
    logic rst_n;

    logic wr_en;
    logic rd_en;

    logic [DATA_WIDTH-1:0] wr_data;
    logic [DATA_WIDTH-1:0] rd_data;

    logic full;
    logic empty;

    logic [$clog2(DEPTH+1)-1:0] count;

    integer errors;

    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .full(full),
        .empty(empty),
        .count(count)
    );

    // Clock generation: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check_count(
        input integer expected
    );
        begin
            if (count !== expected) begin
                $display(
                    "ERROR: Expected count=%0d, Actual=%0d",
                    expected, count
                );
                errors = errors + 1;
            end
        end
    endtask

    task automatic write_item(
        input logic [DATA_WIDTH-1:0] data
    );
        begin
            @(negedge clk);
            wr_en = 1;
            wr_data = data;
            rd_en = 0;

            @(posedge clk);
            #1;

            wr_en = 0;
        end
    endtask

    task automatic read_item(
        input logic [DATA_WIDTH-1:0] expected
    );
        begin
            @(negedge clk);
            rd_en = 1;
            wr_en = 0;

            #1;

            if (rd_data !== expected) begin
                $display(
                    "ERROR: Expected=%h, Actual=%h",
                    expected, rd_data
                );
                errors = errors + 1;
            end

            @(posedge clk);
            #1;

            rd_en = 0;
        end
    endtask

    initial begin

        $dumpfile("sim/fifo.vcd");
        $dumpvars(0, tb_fifo);

        errors = 0;
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;

        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        // Test 1: Empty after reset
        check_count(0);

        if (!empty) begin
            $display("ERROR: FIFO should be empty");
            errors = errors + 1;
        end

        // Test 2: Write four entries
        write_item(32'h10);
        write_item(32'h20);
        write_item(32'h30);
        write_item(32'h40);

        check_count(4);

        if (!full) begin
            $display("ERROR: FIFO should be full");
            errors = errors + 1;
        end

        // Test 3: Attempt write while full
        write_item(32'h50);
        check_count(4);

        // Test 4: Read entries in FIFO order
        read_item(32'h10);
        read_item(32'h20);
        read_item(32'h30);
        read_item(32'h40);

        check_count(0);

        if (!empty) begin
            $display("ERROR: FIFO should be empty");
            errors = errors + 1;
        end

        // Test 5: Attempt read while empty
        @(negedge clk);
        rd_en = 1;
        @(posedge clk);
        #1;
        rd_en = 0;

        check_count(0);

        // Test 6: Simultaneous read and write
        write_item(32'hAA);
        write_item(32'hBB);

        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        wr_data = 32'hCC;

        #1;

        if (rd_data !== 32'hAA) begin
            $display("ERROR: Simultaneous read data mismatch");
            errors = errors + 1;
        end

        @(posedge clk);
        #1;

        wr_en = 0;
        rd_en = 0;

        check_count(2);

        read_item(32'hBB);
        read_item(32'hCC);

        check_count(0);

        if (errors == 0)
            $display("\n========== FIFO TEST PASS ==========");
        else
            $display("\n========== FIFO TEST FAIL: %0d errors ==========", errors);

        $finish;
    end

endmodule
