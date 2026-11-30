`timescale 1ns/1ps
package fifo_uvm_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    localparam int DEPTH = 8;
    `include "fifo_sequences.svh"

    class fifo_driver extends uvm_driver #(fifo_item);
        `uvm_component_utils(fifo_driver)
        virtual fifo_if vif;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
                `uvm_fatal("VIF", "O driver precisa da interface fifo_if")
        endfunction

        task run_phase(uvm_phase phase);
            forever begin
                seq_item_port.get_next_item(req);
                @(negedge vif.clk);
                vif.rst = req.rst;
                vif.wr_en = req.wr_en;
                vif.rd_en = req.rd_en;
                vif.din = req.din;
                @(posedge vif.clk);
                #2; // Monitor observa em +1 ns. O item termina depois da checagem.
                vif.rst = 0;
                vif.wr_en = 0;
                vif.rd_en = 0;
                seq_item_port.item_done();
            end
        endtask
    endclass

    // Uma observação é obtida dos pinos. logic preserva X e Z para a checagem.
    class fifo_observation extends uvm_sequence_item;
        `uvm_object_utils(fifo_observation)
        logic rst, wr_en, rd_en, full, empty;
        logic [7:0] din, dout;
        function new(string name = "fifo_observation");
            super.new(name);
        endfunction
    endclass

    class fifo_monitor extends uvm_monitor;
        `uvm_component_utils(fifo_monitor)
        virtual fifo_if vif;
        uvm_analysis_port #(fifo_observation) observed;

        function new(string name, uvm_component parent);
            super.new(name, parent);
            observed = new("observed", this);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
                `uvm_fatal("VIF", "O monitor precisa da interface fifo_if")
        endfunction

        task run_phase(uvm_phase phase);
            fifo_observation obs;
            forever begin
                @(posedge vif.clk);
                obs = fifo_observation::type_id::create("obs");
                obs.rst = vif.rst;
                obs.wr_en = vif.wr_en;
                obs.rd_en = vif.rd_en;
                obs.din = vif.din;
                #1; // dout, empty e full já refletem a atualização do RTL.
                obs.dout = vif.dout;
                obs.empty = vif.empty;
                obs.full = vif.full;
                observed.write(obs);
            end
        endtask
    endclass

    `include "fifo_scoreboard.svh"

    class fifo_agent extends uvm_agent;
        `uvm_component_utils(fifo_agent)
        uvm_sequencer #(fifo_item) seqr;
        fifo_driver drv;
        fifo_monitor mon;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            seqr = uvm_sequencer#(fifo_item)::type_id::create("seqr", this);
            drv = fifo_driver::type_id::create("drv", this);
            mon = fifo_monitor::type_id::create("mon", this);
        endfunction

        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            drv.seq_item_port.connect(seqr.seq_item_export);
        endfunction
    endclass

    class fifo_env extends uvm_env;
        `uvm_component_utils(fifo_env)
        fifo_agent agent;
        fifo_scoreboard sb;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            agent = fifo_agent::type_id::create("agent", this);
            sb = fifo_scoreboard::type_id::create("sb", this);
        endfunction

        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            agent.mon.observed.connect(sb.input_export);
        endfunction
    endclass

    class fifo_test extends uvm_test;
        `uvm_component_utils(fifo_test)
        fifo_env env;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env = fifo_env::type_id::create("env", this);
        endfunction

        task run_phase(uvm_phase phase);
            string mode;
            fifo_smoke_seq seq;
            int expected_cycles;
            phase.raise_objection(this);
            if (!$value$plusargs("CASO=%s", mode)) mode = "smoke";
            case (mode)
                "smoke": begin
                    seq = fifo_smoke_seq::type_id::create("seq");
                    expected_cycles = 8;
                end
                "dirigido": begin
                    seq = fifo_directed_seq::type_id::create("seq");
                    expected_cycles = 150;
                end
                "aleatorio": begin
                    seq = fifo_random_seq::type_id::create("seq");
                    expected_cycles = 350;
                end
                default: `uvm_fatal("CASO", $sformatf("Caso desconhecido: %s", mode))
            endcase
            seq.start(env.agent.seqr);
            if (env.sb.cycles !== expected_cycles || env.sb.model.size() != 0)
                `uvm_fatal("FIM", $sformatf("ciclos=%0d esperados=%0d itens restantes=%0d",
                            env.sb.cycles, expected_cycles, env.sb.model.size()))
            if (mode == "smoke" && (env.sb.writes !== 3 || env.sb.reads !== 3))
                `uvm_fatal("SMOKE", "Esperava 3 escritas aceitas e 3 leituras aceitas")
            `uvm_info("FIFO_OK", $sformatf("caso=%s ciclos=%0d escritas=%0d leituras=%0d",
                      mode, env.sb.cycles, env.sb.writes, env.sb.reads), UVM_NONE)
            phase.drop_objection(this);
        endtask
    endclass
endpackage
