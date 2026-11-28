`timescale 1ns/1ps

module tb_rr_encoder_compare;

    localparam NUM_PORTS = 5;
    localparam PTR_WIDTH = 3;

    logic [NUM_PORTS-1:0] req;
    logic [PTR_WIDTH-1:0] priority_ptr;

    wire base_valid, opt_valid;
    wire [PTR_WIDTH-1:0] base_index, opt_index;

    integer tests = 0;
    integer errors = 0;

    rr_priority_encoder baseline (
        .req(req),
        .priority_ptr(priority_ptr),
        .grant_valid(base_valid),
        .grant_index(base_index)
    );

    rr_priority_encoder_optimized optimized (
        .req(req),
        .priority_ptr(priority_ptr),
        .grant_valid(opt_valid),
        .grant_index(opt_index)
    );

    initial begin
        for (int ptr = 0; ptr < NUM_PORTS; ptr++) begin
            for (int mask = 0; mask < (1 << NUM_PORTS); mask++) begin

                priority_ptr = ptr;
                req = mask;

                #1;
                tests++;

                if (base_valid !== opt_valid ||
                    base_index !== opt_index) begin

                    errors++;

                    $display(
                        "Mismatch: ptr=%0d req=%b base=%b/%0d opt=%b/%0d",
                        ptr, req,
                        base_valid, base_index,
                        opt_valid, opt_index
                    );
                end
            end
        end

        $display("-----------------------------");
        $display("Comparisons: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("PASS: Optimized encoder matches baseline");
        else
            $fatal(1, "FAIL: Encoder mismatch");

        $finish;
    end

endmodule
