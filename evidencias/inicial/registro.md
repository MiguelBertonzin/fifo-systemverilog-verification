# FIFO síncrona de 8 posições × 8 bits
Simulador do laboratório: AMD XSim 2024.2 em Ubuntu. Resultados obtidos nas execuções e capturas enviadas por Miguel.

| Ensaio | Resultado observado | Evidência disponível |
|---|---|---|
| Escrita e leitura de 10, 20 e 30 | ALL TESTS PASSED aos 86 ns | Saída do terminal enviada na conversa |
| Limites e acesso simultâneo | ALL TESTS PASSED aos 316 ns | Saída do terminal enviada na conversa |
| Scoreboard com 200 ciclos aleatórios | 244 ciclos verificados aos 2437 ns | Saída do terminal enviada na conversa |
| Execução dirigida com cobertura | 45 ciclos verificados aos 447 ns | Saída do terminal enviada na conversa |
| Cobertura funcional dirigida | Grupo 91,6667%. Cruzamento ocupação × pedido 9/12 (75%). | Captura do cruzamento em cross_9_de_12.png e captura anterior do grupo na conversa |

Os bins pendentes nessa execução eram vazia × ocioso, parcial × ocioso e cheia × somente leitura. As medições das próximas execuções devem ser adicionadas com a configuração, semente, código, log e relatório correspondentes.
