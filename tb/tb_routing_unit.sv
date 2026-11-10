`timescale 1ns/1ps

module tb_routing_unit;

    logic [1:0] current_x, current_y;
    logic [1:0] dest_x, dest_y;
    logic [2:0] out_port;
    
    integer i,j,k,l;
    reg[2:0] expected_calc;
    integer tests = 0;
    integer errors = 0;

    localparam [2:0] NORTH = 3'd0;
    localparam [2:0] SOUTH = 3'd1;
    localparam [2:0] EAST  = 3'd2;
    localparam [2:0] WEST  = 3'd3;
    localparam [2:0] LOCAL = 3'd4;

    routing_unit dut (
        .current_x(current_x),
        .current_y(current_y),
        .dest_x(dest_x),
        .dest_y(dest_y),
        .out_port(out_port)
    );

    task automatic check_route(
        input [1:0] cx,
        input [1:0] cy,
        input [1:0] dx,
        input [1:0] dy,
        input [2:0] expected
    );
    begin
        current_x = cx;
        current_y = cy;
        dest_x = dx;
        dest_y = dy;

        #1;
        tests = tests + 1;

        if (out_port !== expected) begin
            errors = errors + 1;
            $display("FAIL: current=(%0d,%0d), dest=(%0d,%0d), expected=%0d, got=%0d",
                     cx, cy, dx, dy, expected, out_port);
        end
        else begin
            $display("PASS: current=(%0d,%0d), dest=(%0d,%0d), port=%0d",
                     cx, cy, dx, dy, out_port);
        end
    end
    endtask

    initial begin
        // Basic direction tests
        check_route(1, 2, 3, 2, EAST);
        check_route(1, 2, 0, 2, WEST);
        check_route(1, 2, 1, 0, NORTH);
        check_route(1, 2, 1, 3, SOUTH);
        check_route(1, 2, 1, 2, LOCAL);

        // Verify X direction has priority over Y
        check_route(1, 2, 3, 0, EAST);
        check_route(1, 2, 0, 3, WEST);
        check_route(1, 2, 2, 3, EAST);
        check_route(1, 2, 2, 1, EAST);

        // Boundary coordinate tests
        check_route(0, 0, 3, 3, EAST);
        check_route(3, 3, 0, 0, WEST);
                // Exhaustive test: all current and destination coordinates
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                for (k = 0; k < 4; k = k + 1) begin
                    for (l = 0; l < 4; l = l + 1) begin

                        if (k > i)
                            expected_calc = EAST;
                        else if (k < i)
                            expected_calc = WEST;
                        else if (l < j)
                            expected_calc = NORTH;
                        else if (l > j)
                            expected_calc = SOUTH;
                        else
                            expected_calc = LOCAL;

                        check_route(i, j, k, l, expected_calc);

                    end
                end
            end
        end
        $display("--------------------------------");
        $display("Total tests: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("========== ROUTING TEST PASS ==========");
        else
            $display("========== ROUTING TEST FAIL ==========");

        $finish;
    end

endmodule
