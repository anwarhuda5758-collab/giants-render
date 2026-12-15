#!/usr/bin/env bash
set -euo pipefail
git clone --depth 1 https://github.com/harry0703/MoneyPrinterTurbo.git mpt
cd mpt
git log -1 --format='commit %H'
python3 -m pip install --upgrade pip
python3 -m pip install -r requirements.txt
python3 cli.py --help | head -30
mkdir -p ../output
echo "MoneyPrinterTurbo terpasang di GitHub Actions Pro" > ../output/moneyprinterturbo.txt
cat ../output/moneyprinterturbo.txt
