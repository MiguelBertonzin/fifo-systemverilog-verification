`timescale 1ns/1ps
 module fifo (
    input  logic       clk,
    input  logic       rst,
    input  logic       wr_en,
    input  logic       rd_en,
    input  logic [7:0] din,

    output logic [7:0] dout,
    output logic       full,
    output logic       empty
);

    logic [7:0] mem [0:7];

    logic [2:0] wr_ptr;
    logic [2:0] rd_ptr;
    logic [3:0] count;

    logic wr_accept;
    logic rd_accept;

    assign full  = (count == 4'd8);
    assign empty = (count == 4'd0);

    assign wr_accept = wr_en && !full;
    assign rd_accept = rd_en && !empty;

    always_ff @(posedge clk) begin

        if (rst) begin
            wr_ptr <= 0;
            rd_ptr <= 0;
            count  <= 0;
            dout   <= 0;

        end else begin

            if (wr_accept) begin
                mem[wr_ptr] <= din;
                wr_ptr <= wr_ptr + 3'd1;
            end

            if (rd_accept) begin
                dout <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 3'd1;
            end

            case ({wr_accept, rd_accept})
                2'b10: count <= count + 4'd1;
                2'b01: count <= count - 4'd1;
                default: count <= count;
            endcase

        end
    end

endmodule
