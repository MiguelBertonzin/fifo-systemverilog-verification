#!/usr/bin/env bash
set -euo pipefail

caso=${1:-smoke}
seed=${2:-10}
case "$caso" in
  smoke|dirigido|aleatorio) ;;
  *) echo "Uso: bash uvm/rodar.sh {smoke|dirigido|aleatorio} [semente]" >&2; exit 2 ;;
esac
if [[ ! "$seed" =~ ^[0-9]+$ ]]; then
    echo "Use uma semente inteira, por exemplo 10." >&2
    exit 2
fi
uvm_dir="$(cd "$(dirname "$0")" && pwd)"
raiz="$(dirname "$uvm_dir")"
for arquivo in "$raiz/rtl/fifo.sv" "$raiz/fifo-lab/estimulos.svh"; do
    if [[ ! -r "$arquivo" ]]; then
        echo "Arquivo necessário: $arquivo. Extraia o ZIP na raiz do projeto FIFO." >&2
        exit 2
    fi
done
for ferramenta in xvlog xelab xsim xcrg; do
    if ! command -v "$ferramenta" >/dev/null; then
        echo "Carregue o ambiente do Vivado 2024.2. Comando ausente: $ferramenta" >&2
        exit 2
    fi
done
mkdir -p "$raiz/evidencias"
pasta="$(mktemp -d "$raiz/evidencias/uvm-${caso}-s${seed}-XXXXXX")"
echo "Evidências: $pasta"
cd "$pasta"
printf 'caso=%s\nsemente=%s\n' "$caso" "$seed" > ensaio.txt
opcoes=(-testplusarg "CASO=$caso" -sv_seed "$seed" -cov_db_name fifo_uvm)
if [[ "$caso" == smoke ]]; then
    opcoes+=(-testplusarg TRACE_FIFO)
fi
xvlog -sv -L uvm -i "$uvm_dir" -i "$raiz/fifo-lab" "$raiz/rtl/fifo.sv" \
    "$uvm_dir/fifo_if.sv" "$uvm_dir/fifo_uvm_pkg.sv" "$uvm_dir/tb_fifo_uvm.sv" 2>&1 | tee compilacao.txt
xelab -L uvm -timescale 1ns/1ps work.tb_fifo_uvm -debug typical -s fifo_uvm_sim 2>&1 | tee elaboracao.txt
xsim fifo_uvm_sim -R "${opcoes[@]}" 2>&1 | tee simulacao.txt

# Alguns simuladores terminam o processo normalmente mesmo após um erro UVM.
if ! grep -Fq "[FIFO_OK] caso=$caso " simulacao.txt ||
   ! grep -Eq 'UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' simulacao.txt ||
   ! grep -Eq 'UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' simulacao.txt; then
    echo "Execução sem aprovação. Consulte $pasta/simulacao.txt" >&2
    exit 1
fi
xcrg -dir ./xsim.covdb -db_name fifo_uvm -report_dir ./cobertura -report_format html 2>&1 | tee cobertura.txt
echo "PASS $caso (semente $seed)"
echo "Log: $pasta/simulacao.txt"
echo "Cobertura: $pasta/cobertura/functionalCoverageReport/dashboard.html"
