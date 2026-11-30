`timescale 1ns/1ps
interface fifo_if(input logic clk);
    // O primeiro posedge já encontra o reset ativo.
    logic rst = 1;
    logic wr_en = 0, rd_en = 0;
    logic [7:0] din = 0;
    logic [7:0] dout;
    logic full, empty;
endinterface
