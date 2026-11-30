class fifo_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(fifo_scoreboard)
    uvm_analysis_imp #(fifo_observation, fifo_scoreboard) input_export;
    logic [7:0] model[$];
    logic [7:0] expected_dout;
    int unsigned cycles = 0, writes = 0, reads = 0;
    int occupancy_before;
    bit [1:0] request_bits;
    bit trace_enabled;

    covergroup fifo_coverage;
        occupancy: coverpoint occupancy_before {
            bins fifo_empty = {0};
            bins fifo_partial = {[1:7]};
            bins fifo_full = {8};
        }
        request: coverpoint request_bits {
            bins idle = {0};
            bins read_only = {1};
            bins write_only = {2};
            bins read_write = {3};
        }
        occupancy_by_request: cross occupancy, request;
    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        input_export = new("input_export", this);
        fifo_coverage = new();
        trace_enabled = $test$plusargs("TRACE_FIFO");
    endfunction

    function void write(fifo_observation obs);
        bit expected_full, expected_empty;
        cycles++;
        if ($isunknown({obs.rst, obs.wr_en, obs.rd_en, obs.din}))
            `uvm_fatal("FIFO_X", $sformatf("Entrada indefinida no ciclo %0d", cycles))
        occupancy_before = model.size();
        if (obs.rst) begin
            model.delete();
            expected_dout = 0;
        end else begin
            request_bits = {obs.wr_en, obs.rd_en};
            fifo_coverage.sample();
            if (obs.rd_en && occupancy_before > 0) begin
                expected_dout = model.pop_front();
                reads++;
            end
            if (obs.wr_en && occupancy_before < DEPTH) begin
                model.push_back(obs.din);
                writes++;
            end
        end
        expected_empty = (model.size() == 0);
        expected_full = (model.size() == DEPTH);
        if (trace_enabled)
            `uvm_info("CICLO", $sformatf("c=%0d rst=%b wr=%b rd=%b din=%0d ocup=%0d->%0d esperado=%0d dout=%0d empty=%b full=%b",
                      cycles, obs.rst, obs.wr_en, obs.rd_en, obs.din, occupancy_before,
                      model.size(), expected_dout, obs.dout, obs.empty, obs.full), UVM_LOW)
        if (obs.dout !== expected_dout || obs.empty !== expected_empty || obs.full !== expected_full)
            `uvm_fatal("FIFO_MISMATCH", $sformatf("c=%0d rst=%b wr=%b rd=%b din=%0d ocup=%0d->%0d dout=%0d/%0d empty=%b/%b full=%b/%b (obtido/esperado)",
                       cycles, obs.rst, obs.wr_en, obs.rd_en, obs.din, occupancy_before,
                       model.size(), obs.dout, expected_dout, obs.empty, expected_empty, obs.full, expected_full))
    endfunction
endclass
