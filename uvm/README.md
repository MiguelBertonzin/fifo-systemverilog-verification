# Verificação da FIFO com UVM

Exercício para o projeto `fifo-systemverilog-verification`. O DUT é a FIFO síncrona de 8 palavras de 8 bits do arquivo `rtl/fifo.sv`. O primeiro teste acompanha três escritas e quatro pedidos de leitura. Depois, o mesmo ambiente aceita a suíte dirigida e a sequência com pedidos aleatórios.

## Primeira simulação

No terminal do Vivado 2024.2, entre na pasta do projeto que contém `rtl/`, `fifo-lab/` e esta pasta `uvm/`. Execute:

```bash
bash uvm/rodar.sh smoke
```

O script usa a biblioteca UVM 1.2 distribuída com o XSim. Ele passa `-L uvm` a `xvlog` e `xelab`. A compilação começa pelo RTL e pela interface. Em seguida vêm o package das classes e o módulo que instancia a FIFO. O simulador começa no módulo `tb_fifo_uvm`, onde `run_test("fifo_test")` inicia o ambiente.

Cada rodada imprime o caminho para seus logs e seu relatório de cobertura. No smoke, procure as linhas com o identificador `[CICLO]`. Elas mostram os valores observados em cada borda e o valor previsto pelo scoreboard. A tabela é a previsão a conferir no seu log.

| Ciclo | Pedido | Ocupação antes e depois | Saída esperada |
|---:|---|---|---:|
| 1 | Reset síncrono | 0 → 0 | 0 |
| 2 | Escrever 10 | 0 → 1 | 0 |
| 3 | Escrever 20 | 1 → 2 | 0 |
| 4 | Escrever 30 | 2 → 3 | 0 |
| 5 | Ler | 3 → 2 | 10 |
| 6 | Ler | 2 → 1 | 20 |
| 7 | Ler | 1 → 0 | 30 |
| 8 | Pedir leitura com a fila vazia | 0 → 0 | 30 |

A quarta tentativa de leitura conserva o valor registrado em `dout`. A contagem esperada é de três escritas aceitas e três leituras aceitas. O script confere o marcador `[FIFO_OK]` e o resumo final com zero `UVM_ERROR` e zero `UVM_FATAL`. Com uma divergência de dados ou flags, `[FIFO_MISMATCH]` indica o ciclo, a ocupação e os valores obtidos e esperados.

## Siga o dado 10 no código

1. Em `fifo_sequences.svh`, abra `fifo_smoke_seq::body()`. A chamada `step(1, 0, 10)` constrói um `fifo_item` com pedido de escrita e dado 10. `start_item` e `finish_item` coordenam a entrega com o sequencer.
2. Em `fifo_uvm_pkg.sv`, procure `fifo_driver`. Ele recebe o item por `get_next_item` e aciona os sinais na borda de descida. Na borda de subida seguinte, a FIFO avalia o pedido. A classe acessa os pinos por uma `virtual interface`. Em `tb_fifo_uvm.sv`, você vê a instância física dessa interface, conectada à instância `fifo dut`.
3. No mesmo package, `fifo_monitor` amostra os pedidos nos pinos na borda de subida. Ele espera 1 ns para as saídas refletirem a atualização dos registradores. Publica a observação pela porta `observed`. O clock deste exemplo tem período de 10 ns.
4. Em `fifo_scoreboard.svh`, procure `write(fifo_observation obs)`. O scoreboard insere 10 no fim de sua fila de referência. No primeiro pedido de leitura aceito, remove 10 da frente e compara com `dout`. Ele também compara `empty` e `full` em cada ciclo. As decisões de leitura e escrita usam a ocupação da fila de referência **antes** da borda.
5. Volte ao final de `fifo_uvm_pkg.sv`. O `agent` conecta driver e sequencer e contém o monitor. O `env` conecta a saída do monitor à entrada do scoreboard. O `test` seleciona a sequência. As chamadas `raise_objection` e `drop_objection` mantêm a simulação ativa até o último item ser conferido.

## Segundo exercício: repetir a suíte de 150 ciclos

```bash
bash uvm/rodar.sh dirigido
```

A sequência inclui o smoke, aplica os casos de limite e reset da suíte anterior e reutiliza diretamente `fifo-lab/estimulos.svh` para os casos adicionais. O scoreboard amostra a ocupação anterior e os pedidos de leitura/escrita em cada ciclo fora de reset. Abra o HTML indicado no fim do comando e selecione o cruzamento `occupancy_by_request`. O alvo é 12/12 bins em 150 ciclos. Para avaliar equivalência com a suíte original, compare os contadores **por bin** com a coluna do dirigido em `evidencias/2026-11-30/cobertura_cross.csv`. Guarde o novo log e a captura desse relatório como evidência UVM.

## Terceiro exercício: testar outras sequências de pedidos

```bash
for s in 10 20 30 40 50; do
    bash uvm/rodar.sh aleatorio "$s" || break
done
```

Cada rodada insere 200 itens com `wr_en`, `rd_en` e `din` sorteados por `randomize()` antes da drenagem final. O total previsto é de 350 ciclos com o reset inicial. Use o mesmo modo e a mesma semente para reproduzir uma execução nesta versão do ambiente. A implementação anterior usa `$urandom`, portanto a comparação entre os ambientes aleatórios é pelo comportamento verificado, sem exigir os mesmos valores a cada ciclo.

## Arquivos de evidência

O script cria uma pasta por execução dentro de `evidencias/`. `simulacao.txt` contém o log do XSim. `ensaio.txt` identifica o modo e a semente. A página inicial do relatório fica em `cobertura/functionalCoverageReport/dashboard.html`. As medições já publicadas da suíte SystemVerilog continuam como referência. Registre os resultados do UVM após a execução no laboratório.

## Referências

- [Accellera, UVM 1.2 User’s Guide, seção 1.1](https://accellera.org/images/downloads/standards/uvm/uvm_users_guide_1.2.pdf)
- [AMD, UG900 para Vivado 2024.2, suporte a UVM](https://docs.amd.com/r/2024.2-English/ug900-vivado-logic-simulation/Universal-Verification-Methodology-UVM-Support)
