// Incluído dentro do package fifo_uvm_pkg.
class fifo_item extends uvm_sequence_item;
    `uvm_object_utils(fifo_item)
    rand bit wr_en, rd_en;
    rand bit [7:0] din;
    bit rst;
    function new(string name = "fifo_item");
        super.new(name);
    endfunction
endclass

class fifo_smoke_seq extends uvm_sequence #(fifo_item);
    `uvm_object_utils(fifo_smoke_seq)
    function new(string name = "fifo_smoke_seq");
        super.new(name);
    endfunction

    task step(bit wr, bit rd, bit [7:0] data = 0, bit reset = 0);
        fifo_item item = fifo_item::type_id::create("item");
        start_item(item);
        item.wr_en = wr;
        item.rd_en = rd;
        item.din = data;
        item.rst = reset;
        finish_item(item);
    endtask

    virtual task body();
        step(1, 0, 10);
        step(1, 0, 20);
        step(1, 0, 30);
        repeat (4) step(0, 1); // A 4ª leitura encontra a FIFO vazia.
    endtask
endclass

class fifo_directed_seq extends fifo_smoke_seq;
    `uvm_object_utils(fifo_directed_seq)
    function new(string name = "fifo_directed_seq");
        super.new(name);
    endfunction

    // A sequência aleatória insere seus pedidos aqui, antes da drenagem final.
    virtual task extra_requests();
    endtask

    virtual task body();
        super.body();
        for (int value = 1; value <= DEPTH; value++)
            step(1, 0, value[7:0]);
        step(0, 0);
        step(1, 0, 99);
        step(1, 1, 100);
        repeat (DEPTH - 1) step(0, 1);

        step(1, 0, 40);
        step(1, 0, 50);
        step(1, 1, 60);
        repeat (2) step(0, 1);
        step(1, 1, 70);
        step(0, 1);

        step(1, 0, 81);
        step(1, 0, 82);
        step(0, 0, 0, 1);
        step(0, 1);

        // Mesmos estímulos adicionais usados pelo seu rodar.py.
        `include "estimulos.svh"

        extra_requests();
        repeat (DEPTH) step(0, 1);
    endtask
endclass

class fifo_random_seq extends fifo_directed_seq;
    `uvm_object_utils(fifo_random_seq)
    function new(string name = "fifo_random_seq");
        super.new(name);
    endfunction

    virtual task extra_requests();
        repeat (200) begin
            fifo_item item = fifo_item::type_id::create("random_item");
            start_item(item);
            if (!item.randomize())
                `uvm_fatal("RANDOM", "Falha ao sortear wr_en, rd_en e din")
            finish_item(item);
        end
    endtask
endclass
