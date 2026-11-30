# Verificação da FIFO síncrona em SystemVerilog

Coleta de 30 de novembro de 2026 no AMD XSim 2024.2. FIFO com oito posições de oito bits.

| Execução | Identificador no laboratório | Scoreboard | Cruzamento ocupação × pedido |
|---|---|---:|---:|
| Baseline dirigido | `baseline-lk7_tjdl` | PASS, 45 ciclos | 9/12 (75%) |
| Testes dirigidos ampliados | `dirigido-2wjthe4p` | PASS, 150 ciclos | 12/12 (100%) |
| Regressão com as sementes 10, 20, 30, 40 e 50 | `regressao-12h73l_p` | 5/5 PASS, 350 ciclos por execução | Relatórios individuais gerados no laboratório |

A suíte ampliada exercitou ociosidade com a FIFO vazia e parcialmente ocupada, leitura isolada com a FIFO cheia, reset síncrono com pedidos ativos, transições de `empty` e `full` e 32 operações simultâneas em cada ocupação inicial de 1 e 7. A cobertura do cruzamento subiu 25 pontos percentuais. Os três bins que faltavam tiveram uma ocorrência cada na execução dirigida ampliada.

![Cruzamento dirigido ampliado com 12 bins cobertos](cross_12_de_12.png)

A [captura do baseline](../inicial/cross_9_de_12.png) registra a execução de 9/12. O [CSV do cruzamento](cobertura_cross.csv) transcreve os contadores das duas capturas. Os [CSV do baseline](baseline_resumo.csv), [dos testes ampliados](dirigido_resumo.csv) e [da regressão](regressao_resumo.csv) reproduzem as saídas enviadas pelo terminal. O [trecho de terminal](terminal.txt) registra os comandos do script e os resultados exibidos.

A regressão somou 1.750 ciclos verificados. Cada execução incluiu 150 ciclos da suíte dirigida ampliada e 200 ciclos de estímulos aleatórios. As pastas originais em `evidencias/` no laboratório contêm as fontes compiladas, os logs e os relatórios HTML de cada execução.
