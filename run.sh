#!/usr/bin/env bash
# Yksi tiedosto: asentaa riippuvuudet, generoi avaimet ja avaa valikon.
#   bash run.sh
set -eu
cd "$(dirname "$0")"

PY=".venv/bin/python"
if [ ! -x "$PY" ]; then
  echo "[+] luodaan venv"
  python3 -m venv .venv
  .venv/bin/pip install -q --upgrade pip
  .venv/bin/pip install -q -r requirements.txt
fi

if [ -z "${TMX_TOKEN:-}" ]; then
  TMX_TOKEN="$("$PY" -c 'import secrets; print(secrets.token_urlsafe(24))')"
fi
if [ -z "${TMX_BOOTSTRAP:-}" ]; then
  TMX_BOOTSTRAP="$("$PY" -c 'import secrets; print(secrets.token_urlsafe(24))')"
fi
export TMX_TOKEN TMX_BOOTSTRAP
export TMX_C2="${TMX_C2:-http://127.0.0.1:8080}"
export TMX_PHISH="${TMX_PHISH:-http://127.0.0.1:8081}"

exec "$PY" tmx.py run
