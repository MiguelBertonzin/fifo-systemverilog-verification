"""Execute na raiz de fifo-verification usando o ambiente do Vivado."""
import argparse
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

lab = Path(__file__).resolve().parent
root = Path.cwd()
parser = argparse.ArgumentParser()
parser.add_argument("modo", choices=["baseline", "dirigido", "regressao"])
args = parser.parse_args()
rtl = root / "rtl/fifo.sv"
tb = root / "tb/tb_fifo_scoreboard.sv"
text = tb.read_text()
if not rtl.is_file() or "occupancy_by_request" not in text:
    sys_msg = "Execute na raiz do projeto com o scoreboard que já mede occupancy_by_request."
    raise SystemExit(sys_msg)

# Cada coleta tem sua própria cópia do código, inclusive a versão anterior.
parent = root / "evidencias"
parent.mkdir(exist_ok=True)
run = Path(tempfile.mkdtemp(prefix=args.modo + "-", dir=str(parent)))
print("Evidências:", run, flush=True)
src = run / "fontes"
src.mkdir()
shutil.copy2(rtl, src / rtl.name)
stimulus = (lab / "estimulos.svh").read_text()
if args.modo != "baseline":
    anchor = 'if (!$test$plusargs("DIRECTED_ONLY")) begin'
    if text.count(anchor) != 1:
        raise SystemExit("Não localizei o bloco DIRECTED_ONLY esperado. Envie o .sv atual.")
    at = text.rfind("\n", 0, text.index(anchor)) + 1
    text = text[:at] + stimulus + text[at:]
    # Verifica as flags nas quatro transições de fronteira, após a atualização do RTL.
    anchor = "        if (dout !== expected_dout"
    if text.count(anchor) != 1:
        raise SystemExit("Não localizei a comparação de saídas do scoreboard. Envie o .sv atual.")
    checks = """        if (!rst) begin
            if (occupancy_before == 0 && occupancy_after == 1)
                assert (empty === 1'b0) else $fatal(1, "empty at 0->1");
            if (occupancy_before == 1 && occupancy_after == 0)
                assert (empty === 1'b1) else $fatal(1, "empty at 1->0");
            if (occupancy_before == DEPTH-1 && occupancy_after == DEPTH)
                assert (full === 1'b1) else $fatal(1, "full at 7->8");
            if (occupancy_before == DEPTH && occupancy_after == DEPTH-1)
                assert (full === 1'b0) else $fatal(1, "full at 8->7");
        end
"""
    text = text.replace(anchor, checks + anchor)
(src / tb.name).write_text(text)
work = Path(tempfile.mkdtemp(prefix="fifo-xsim-"))
def execute(cmd, log):
    import shlex
    with (run / "comandos.txt").open("a") as out:
        print(shlex.join(cmd), file=out)
    with log.open("w") as out:
        result = subprocess.run(cmd, cwd=work, stdout=out, stderr=subprocess.STDOUT)
    if result.returncode:
        raise SystemExit(f"Falhou: {cmd[0]}. Consulte {log}")
    return log.read_text(errors="replace")

try:
    execute(["vivado", "-version"], run / "versao.txt")
    execute(["xvlog", "-sv", str(src / rtl.name), str(src / tb.name)], run / "compilacao.log")
    execute(["xelab", "work.tb_fifo_scoreboard", "-debug", "typical", "-s", "fifo_sim"], run / "elaboracao.log")
    seeds = [10, 20, 30, 40, 50] if args.modo == "regressao" else [None]
    with (run / "resumo.csv").open("w", buffering=1) as summary:
        print("ensaio,resultado,ciclos", file=summary)
        for seed in seeds:
            label = "directed" if seed is None else f"seed_{seed}"
            opts = ["-testplusarg", "DIRECTED_ONLY"] if seed is None else ["-sv_seed", str(seed)]
            log = run / (label + ".log")
            try:
                output = execute(["xsim", "fifo_sim", "-R", "-cov_db_name", label] + opts, log)
                match = re.search(r"^SCOREBOARD PASS: (\d+) cycles checked", output, re.M)
                if not match or re.search(r"^(?:Fatal|Error):", output, re.M | re.I):
                    raise SystemExit(f"Simulação sem aprovação. Consulte {log}")
            except SystemExit:
                print(f"{label},FAIL,", file=summary)
                raise
            print(f"{label},PASS,{match[1]}", file=summary)
            print(f"{label}: PASS, {match[1]} ciclos", flush=True)
            execute(["xcrg", "-dir", "./xsim.covdb", "-db_name", label,
                     "-report_dir", str(run / label), "-report_format", "html"], run / (label + "_cobertura.log"))
finally:
    shutil.rmtree(work)
print("Captura sugerida: occupancy_by_request no relatório grp0.html.")
