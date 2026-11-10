`timescale 1ns/1ps
module routing_unit #(
    parameter COORD_WIDTH = 2,
    parameter PORT_WIDTH  = 3
)(
    input  logic [COORD_WIDTH-1:0] current_x,
    input  logic [COORD_WIDTH-1:0] current_y,
    input  logic [COORD_WIDTH-1:0] dest_x,
    input  logic [COORD_WIDTH-1:0] dest_y,

    output logic [PORT_WIDTH-1:0] out_port
);

    localparam logic [2:0] NORTH = 3'd0;
    localparam logic [2:0] SOUTH = 3'd1;
    localparam logic [2:0] EAST  = 3'd2;
    localparam logic [2:0] WEST  = 3'd3;
    localparam logic [2:0] LOCAL = 3'd4;

    always_comb begin
        if (dest_x > current_x)
            out_port = EAST;
        else if (dest_x < current_x)
            out_port = WEST;
        else if (dest_y < current_y)
            out_port = NORTH;
        else if (dest_y > current_y)
            out_port = SOUTH;
        else
            out_port = LOCAL;
    end

endmodule
