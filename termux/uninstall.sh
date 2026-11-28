#!/data/data/com.termux/files/usr/bin/bash
# Pysäyttää implantin ja poistaa sen käynnistyskomenton.
set -eu

TMX_DIR="$HOME/.tmx"

pkill -f "$TMX_DIR/implant.py" 2>/dev/null || true
pkill -f "$HOME/.termux/boot/tmx-start.sh" 2>/dev/null || true
rm -f "$HOME/.termux/boot/tmx-start.sh"
termux-wake-unlock 2>/dev/null || true

echo "[+] pysäytetty ja poistettu käynnistyksestä."
echo "    tiedostot jäivät: $TMX_DIR (poista tarvittaessa: rm -rf $TMX_DIR)"
