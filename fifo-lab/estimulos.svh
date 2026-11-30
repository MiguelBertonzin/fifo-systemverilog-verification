        // Testes adicionais de cobertura, reset e retorno dos ponteiros.
        $display("TEST: idle at empty and partial occupancy");
        step(0, 0);
        step(1, 0, 8'h21);
        step(0, 0);
        step(0, 1);

        $display("TEST: read only at full; drain all eight words");
        for (int i = 0; i < DEPTH; i++)
            step(1, 0, 8'h30 + i);
        repeat (DEPTH) step(0, 1);

        $display("TEST: synchronous reset overrides read and write");
        step(1, 0, 8'h51);
        step(1, 0, 8'h52);
        step(1, 1, 8'hEE, 1);
        step(1, 0, 8'hA5);
        step(0, 1);

        for (int level = 1; level <= 7; level += 6) begin
            $display("TEST: 32 simultaneous operations, starting occupancy=%0d", level);
            for (int i = 0; i < level; i++)
                step(1, 0, 8'h70 + i);
            for (int i = 0; i < 32; i++)
                step(1, 1, 8'h90 + i);
            repeat (level) step(0, 1);
        end

