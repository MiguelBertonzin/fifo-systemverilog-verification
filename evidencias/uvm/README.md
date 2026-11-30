# Resultados da FIFO em UVM

Executei os testes com UVM 1.2 no Vivado XSim 2024.2. Usei a FIFO síncrona de 8 posições de 8 bits do projeto e apliquei em UVM os mesmos estímulos usados na suíte dirigida ampliada.

| Ensaio | Resultado | Cobertura funcional |
|---|---|---|
| Smoke | PASS em 8 ciclos | Teste básico de reset, ordem de leitura e pedido com a FIFO vazia |
| Dirigido | PASS em 150 ciclos | 12/12 bins no cruzamento ocupação × pedido |
| Regressão | 5/5 PASS, 350 ciclos por semente | Um relatório gerado por semente |

No smoke, escrevi 10, 20 e 30 e pedi quatro leituras. A FIFO devolveu os três valores na ordem esperada. Na quarta tentativa, ela estava vazia e `dout` manteve 30. O teste confirmou três leituras aceitas.

No teste dirigido, comparei cada bin de `occupancy_by_request` com a [coleta da suíte SystemVerilog](../2026-11-30/README.md). As contagens de todos os 12 bins coincidiram. A cobertura amostrou 147 ciclos, com os três ciclos de reset fora da contagem.

![Relatório de cobertura do teste dirigido em UVM com 12 de 12 bins cobertos](cross_dirigido.png)

Rodei a regressão com as sementes 10, 20, 30, 40 e 50. Cada execução verificou 150 ciclos dirigidos e 200 ciclos com pedidos aleatórios. As cinco rodadas somaram 1.750 ciclos, com zero `UVM_ERROR` e zero `UVM_FATAL`.

- [Resultados por execução](resultados.csv)
- [Comparação dos 12 contadores de cobertura](cobertura_dirigida.csv)
- [Trechos do terminal](terminal.txt)
- [Como rodar os testes UVM](../../uvm/README.md)
