module input_buffer #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH = 4
)(
    input logic clk,
    input logic rst_n,

    // Incoming data interface
    input logic in_valid,
    input logic in_vc,
    input logic [DATA_WIDTH-1:0] in_data,
    output logic in_ready,

    // Outgoing data interface
    input logic out_vc,
    input logic out_ready,
    output logic out_valid,
    output logic [DATA_WIDTH-1:0] out_data,

    // VC status signals
    output logic vc0_full,
    output logic vc1_full,
    output logic vc0_empty,
    output logic vc1_empty,

    output logic [$clog2(DEPTH+1)-1:0] vc0_count,
    output logic [$clog2(DEPTH+1)-1:0] vc1_count,

    // Independent head visibility for both virtual channels
    output logic vc0_valid,
    output logic vc1_valid,
    output logic [DATA_WIDTH-1:0] vc0_data,
    output logic [DATA_WIDTH-1:0] vc1_data
);

    logic wr_en0, wr_en1;
    logic rd_en0, rd_en1;

    logic [DATA_WIDTH-1:0] data0, data1;

    // Check whether the selected input VC can accept data
    assign in_ready = in_vc ? !vc1_full : !vc0_full;

    // Generate write enables
    assign wr_en0 = in_valid && in_ready && !in_vc;
    assign wr_en1 = in_valid && in_ready && in_vc;

    // Check whether the selected output VC contains data
    assign out_valid = out_vc ? !vc1_empty : !vc0_empty;

    // Select output data for the existing interface
    assign out_data = out_vc ? data1 : data0;

    // Expose both VC heads independently for router arbitration
    assign vc0_valid = !vc0_empty;
    assign vc1_valid = !vc1_empty;
    assign vc0_data = data0;
    assign vc1_data = data1;

    // Generate read enables after successful handshake
    assign rd_en0 = out_valid && out_ready && !out_vc;
    assign rd_en1 = out_valid && out_ready && out_vc;

    // Virtual Channel 0 FIFO
    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) vc0_fifo (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en0),
        .rd_en(rd_en0),
        .wr_data(in_data),
        .rd_data(data0),
        .full(vc0_full),
        .empty(vc0_empty),
        .count(vc0_count)
    );

    // Virtual Channel 1 FIFO
    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) vc1_fifo (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en1),
        .rd_en(rd_en1),
        .wr_data(in_data),
        .rd_data(data1),
        .full(vc1_full),
        .empty(vc1_empty),
        .count(vc1_count)
    );

endmodule
