# Verificação de uma FIFO em SystemVerilog

Usei este projeto para estudar verificação digital. Comecei com um testbench dirigido para uma FIFO síncrona de 8 posições de 8 bits. Depois implementei um scoreboard, medi a cobertura funcional e usei o relatório para decidir quais casos acrescentar à suíte.

## O que a FIFO faz

A FIFO recebe pedidos de leitura e escrita e sinaliza o estado pelos flags `empty` e `full`. A ocupação antes da borda de subida determina quais pedidos entram naquele ciclo. Com a FIFO parcialmente ocupada, leitura e escrita podem ocorrer juntas. Se estiver vazia, só a escrita é aceita. Se estiver cheia, só a leitura é aceita. O reset é síncrono.

## Como verifiquei

- **Scoreboard.** Uma fila de referência em SystemVerilog calcula os próximos estados a partir dos pedidos e compara `dout`, `empty` e `full` com as saídas do RTL depois da borda de clock.
- **Testes dirigidos.** Exercitei ordem de leitura, operações nos limites, reset com pedidos ativos e retorno dos ponteiros. A suíte inclui 32 operações simultâneas consecutivas com ocupação inicial 1 e outras 32 com ocupação inicial 7.
- **Assertions.** Conferi `empty` e `full` nas transições `0 → 1`, `1 → 0`, `7 → 8` e `8 → 7`.
- **Cobertura funcional.** Cruzei três estados de ocupação antes da operação (vazia, parcial e cheia) com quatro pedidos (ocioso, leitura, escrita e ambos). O baseline revelou três bins sem ocorrência. Acrescentei ciclos ociosos com a FIFO vazia e parcialmente ocupada, além de uma leitura isolada com a FIFO cheia.
- **Regressão.** Rodei a suíte ampliada com 200 ciclos de pedidos aleatórios adicionais por execução e as sementes 10, 20, 30, 40 e 50.

## Resultados

| Execução | Resultado | Cobertura de ocupação × pedido |
|---|---|---:|
| Baseline dirigido | PASS em 45 ciclos | 9/12 (75%) |
| Suíte dirigida ampliada | PASS em 150 ciclos | 12/12 (100%) |
| Regressão | 5/5 PASS, 350 ciclos por execução | Relatórios individuais gerados pelo script |

A porcentagem da tabela se refere aos 12 bins definidos para o cruzamento. Os ensaios foram feitos em simulação RTL no AMD XSim 2024.2, em Ubuntu. A coleta de reúne as capturas de antes e depois, os contadores por bin, os CSVs e os resultados exibidos no terminal. [Evidências da coleta](evidencias/2026-11-30/README.md)

## Como rodar

Com Python 3 e o ambiente do Vivado 2024.2 carregado no terminal, execute na raiz do repositório:

```bash
python3 fifo-lab/rodar.py baseline
python3 fifo-lab/rodar.py dirigido
python3 fifo-lab/rodar.py regressao
```

O script usa `rtl/fifo.sv` e `tb/tb_fifo_scoreboard.sv`. Os modos `dirigido` e `regressao` aplicam os estímulos de `fifo-lab/estimulos.svh` e as assertions a uma cópia do testbench. Cada execução imprime o caminho da pasta com as fontes compiladas, os logs, o CSV e os relatórios HTML. Abra `functionalCoverageReport/grp0.html` dentro da pasta da simulação e selecione `occupancy_by_request` para ver os bins.

## Verificação em UVM

Reapliquei à mesma FIFO os cenários da suíte dirigida usando UVM 1.2. A sequência gera os pedidos, o driver aciona os sinais e o monitor envia ao scoreboard o que observou na interface. O scoreboard usa uma fila de referência para conferir os dados lidos e os flags a cada ciclo.

O teste dirigido passou em 150 ciclos e reproduziu os contadores dos 12 bins do cruzamento ocupação × pedido. Também rodei cinco sementes da regressão em UVM, com 350 ciclos por semente e zero erros UVM. [Resultados e cobertura](evidencias/uvm/README.md)

Rode os testes UVM a partir da raiz do repositório com o ambiente do Vivado carregado.

```bash
bash uvm/rodar.sh smoke
bash uvm/rodar.sh dirigido
bash uvm/rodar.sh aleatorio 10
```

O [guia do testbench UVM](uvm/README.md) descreve o fluxo dos dados e como repetir a regressão.
