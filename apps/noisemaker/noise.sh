#!/usr/bin/env bash
# EXT-NOISE01: benign, clearly labelled "Internet" traffic so the SOC has a normal baseline.
# Run by northstar-noise.timer. Every request carries User-Agent NorthstarNoise/1.0.
set -u
WEB=${NS_WEB:-10.10.20.10}
DNS=${NS_DNS:-10.10.10.1}
UA="NorthstarNoise/1.0 (benign lab traffic; EXT-NOISE01)"
pages=(/ /index.html /about.html /contact.html /products.html /robots.txt)
names=(www.northstar-industries.example mail.northstar-industries.example example.com)
for _ in $(seq 1 $((RANDOM % 6 + 3))); do
  p=${pages[$((RANDOM % ${#pages[@]}))]}
  curl -s -o /dev/null -m 5 -A "$UA" "http://$WEB$p" || true
  dig +short +time=2 +tries=1 "@$DNS" "${names[$((RANDOM % ${#names[@]}))]}" >/dev/null 2>&1 || true
  sleep $((RANDOM % 20 + 5))
done
