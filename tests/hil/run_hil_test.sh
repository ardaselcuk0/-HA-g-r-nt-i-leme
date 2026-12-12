#!/usr/bin/env bash
# hil_top.v icin uctan uca simulasyon testi (karta yuklemeden once)
# Gereken araclar: GNU Octave (ya da MATLAB), Icarus Verilog
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out

echo "[1/3] PC->FPGA bayt akisi uretiliyor..."
octave --no-gui --quiet --eval "generate_hil_vectors('out')"

echo "[2/3] RTL simulasyonu..."
iverilog -g2012 -Wall -o out/hil.vvp \
    ../../fpga/rtl/seq_divider.v ../../fpga/rtl/centroid.v \
    ../../fpga/rtl/uart_rx.v ../../fpga/rtl/uart_tx.v \
    ../../fpga/rtl/hil_top.v ../../fpga/tb/tb_hil_top.v
vvp -n out/hil.vvp +IN=out/pc_to_fpga.hex +OUT=out/fpga_to_pc.hex

echo "[3/3] Karsilastirma..."
octave --no-gui --quiet --eval "ok = compare_hil_results('out'); exit(~ok)"
