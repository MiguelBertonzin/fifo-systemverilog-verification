`timescale 1ns/1ps
module tb_fifo_uvm;
    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    bit clk = 0;
    always #5 clk = ~clk;
    fifo_if bus(clk);

    fifo dut (.clk(clk), .rst(bus.rst), .wr_en(bus.wr_en), .rd_en(bus.rd_en),
              .din(bus.din), .dout(bus.dout), .full(bus.full), .empty(bus.empty));

    initial begin
        uvm_config_db#(virtual fifo_if)::set(null, "uvm_test_top.env.agent.*", "vif", bus);
        run_test("fifo_test");
    end

    initial begin
        #100us;
        $fatal(1, "Timeout: o teste UVM nao terminou em 100 us simulados.");
    end
endmodule
