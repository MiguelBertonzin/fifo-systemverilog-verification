`timescale 1ns/1ps

module tb_fifo_scoreboard;
    localparam int DEPTH = 8;
    typedef logic [7:0] data_t;

    logic clk = 1'b0;
    logic rst = 1'b1;
    logic wr_en = 1'b0;
    logic rd_en = 1'b0;
    data_t din = 8'd0;
    data_t dout;
    logic full, empty;

    data_t expected_queue[$];
    data_t expected_dout;
    int unsigned cycle = 0;

    int coverage_occupancy;
    logic [1:0] coverage_request;

    covergroup fifo_coverage;
        occupancy: coverpoint coverage_occupancy {
            bins fifo_empty   = {0};
            bins fifo_partial = {[1:7]};
            bins fifo_full    = {8};
        }

        request: coverpoint coverage_request {
            bins idle       = {2'b00};
            bins read_only  = {2'b01};
            bins write_only = {2'b10};
            bins read_write = {2'b11};
        }

        occupancy_by_request: cross occupancy, request;
    endgroup

    fifo_coverage fifo_cov = new();

    fifo dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    always #5 clk = ~clk;

    // Aplica os estímulos antes da borda de subida.
    task automatic step(
        input logic write_request,
        input logic read_request,
        input data_t data = 8'd0,
        input logic reset = 1'b0
    );
        @(negedge clk);
        rst   = reset;
        wr_en = write_request;
        rd_en = read_request;
        din   = data;

        @(posedge clk);
        #2; // Aguarda a checagem do scoreboard.
    endtask

    always @(posedge clk) begin : scoreboard
        int occupancy_before;
        int occupancy_after;

        cycle++;
        occupancy_before = expected_queue.size();

        if (!rst) begin
            coverage_occupancy = occupancy_before;
            coverage_request   = {wr_en, rd_en};
            fifo_cov.sample();
        end

        if (rst) begin
            expected_queue.delete();
            expected_dout = 8'd0;
        end else begin
            // As duas decisões usam a ocupação antes da borda.
            if (rd_en && occupancy_before > 0)
                expected_dout = expected_queue.pop_front();

            if (wr_en && occupancy_before < DEPTH)
                expected_queue.push_back(din);
        end

        occupancy_after = expected_queue.size();

        #1; // Confere as saídas após a atualização dos registradores.
        if (dout !== expected_dout ||
            empty !== (occupancy_after == 0) ||
            full !== (occupancy_after == DEPTH)) begin
            $error("cycle=%0d rst=%b wr=%b rd=%b din=%0d occupancy=%0d->%0d",
                   cycle, rst, wr_en, rd_en, din, occupancy_before, occupancy_after);
            $fatal(1, "dout=%0d expected=%0d empty=%b expected=%b full=%b expected=%b",
                   dout, expected_dout, empty, (occupancy_after == 0),
                   full, (occupancy_after == DEPTH));
        end
    end

    initial begin : stimulus
        int unsigned random_bits;

        $display("TEST: write 10, 20, 30 and read four times");
        step(1'b1, 1'b0, 8'd10);
        step(1'b1, 1'b0, 8'd20);
        step(1'b1, 1'b0, 8'd30);
        repeat (4) step(1'b0, 1'b1);

        $display("TEST: fill FIFO, hold it full, reject writes at full, and drain");
        for (int value = 1; value <= DEPTH; value++)
            step(1'b1, 1'b0, value[7:0]);

        step(1'b0, 1'b0); // Cobre fifo_full × idle.
        step(1'b1, 1'b0, 8'd99);
        step(1'b1, 1'b1, 8'd100); // Cheia: aceita somente a leitura.
        repeat (DEPTH - 1) step(1'b0, 1'b1);

        $display("TEST: simultaneous read and write at partial occupancy and at empty");
        step(1'b1, 1'b0, 8'd40);
        step(1'b1, 1'b0, 8'd50);
        step(1'b1, 1'b1, 8'd60);
        repeat (2) step(1'b0, 1'b1);
        step(1'b1, 1'b1, 8'd70); // Vazia: aceita somente a escrita.
        step(1'b0, 1'b1);

        $display("TEST: reset while data is pending");
        step(1'b1, 1'b0, 8'd81);
        step(1'b1, 1'b0, 8'd82);
        step(1'b0, 1'b0, 8'd0, 1'b1);
        step(1'b0, 1'b1);

        if (!$test$plusargs("DIRECTED_ONLY")) begin
            $display("TEST: 200 cycles of random requests");
            repeat (200) begin
                random_bits = $urandom();
                step(random_bits[9], random_bits[8], random_bits[7:0]);
            end
        end

        repeat (DEPTH) step(1'b0, 1'b1);

        $display("SCOREBOARD PASS: %0d cycles checked", cycle);
        $finish;
    end
endmodule
