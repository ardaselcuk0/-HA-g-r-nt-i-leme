#!/usr/bin/env bash
# centroid.v icin uctan uca test: vektor uret -> RTL simulasyonu -> karsilastir
# Gereken araclar: GNU Octave (ya da MATLAB), Icarus Verilog (iverilog, vvp)
# Kullanim: tests/centroid klasorunde  ./run_centroid_test.sh
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out

echo "[1/3] Test vektorleri uretiliyor (Octave)..."
octave --no-gui --quiet --eval "generate_centroid_vectors('out')"

echo "[2/3] RTL simulasyonu (Icarus Verilog)..."
iverilog -g2012 -Wall -o out/sim.vvp \
    ../../fpga/rtl/seq_divider.v \
    ../../fpga/rtl/centroid.v \
    ../../fpga/tb/tb_centroid.v
vvp -n out/sim.vvp +STIM=out/stimulus.hex +RES=out/rtl_results.txt +THRESH=128

echo "[3/3] Sonuclar karsilastiriliyor..."
octave --no-gui --quiet --eval "ok = compare_centroid_results('out'); exit(~ok)"
