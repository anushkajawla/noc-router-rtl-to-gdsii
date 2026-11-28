module fifo #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH = 4
)(
    input  logic clk,
    input  logic rst_n,

    input  logic wr_en,
    input  logic rd_en,

    input  logic [DATA_WIDTH-1:0] wr_data,

    output logic [DATA_WIDTH-1:0] rd_data,

    output logic full,
    output logic empty,

    output logic [$clog2(DEPTH+1)-1:0] count
);

    localparam PTR_WIDTH =
        (DEPTH <= 1) ? 1 : $clog2(DEPTH);

    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    logic [PTR_WIDTH-1:0] wr_ptr;
    logic [PTR_WIDTH-1:0] rd_ptr;

    logic write_fire;
    logic read_fire;

    // Status flags
    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // Accepted operations
    assign write_fire = wr_en && !full;
    assign read_fire  = rd_en && !empty;

    // Front data is visible whenever FIFO is non-empty
    assign rd_data = empty ? '0 : mem[rd_ptr];

    // Pointer and occupancy updates
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            wr_ptr <= '0;
            rd_ptr <= '0;
            count  <= '0;
        end
        else begin

            if (write_fire) begin
                mem[wr_ptr] <= wr_data;

                if (wr_ptr == DEPTH-1)
                    wr_ptr <= '0;
                else
                    wr_ptr <= wr_ptr + 1'b1;
            end

            if (read_fire) begin
                if (rd_ptr == DEPTH-1)
                    rd_ptr <= '0;
                else
                    rd_ptr <= rd_ptr + 1'b1;
            end

            case ({write_fire, read_fire})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase

        end
    end

endmodule
