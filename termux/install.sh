#!/data/data/com.termux/files/usr/bin/bash
# Asentaa implantin Termuxiin sille laitteelle, jonka hallinnan omistat.
#   bash install.sh <c2-url> <bootstrap-key> [nimi]
set -eu

HERE="$(cd "$(dirname "$0")" && pwd)"
IMPLANT_SRC="$HERE/../implant.py"
TMX_DIR="$HOME/.tmx"
PYTHON="${TMX_PYTHON:-/data/data/com.termux/files/usr/bin/python}"

usage() {
  echo "käyttö: bash install.sh <c2-url> <bootstrap-key> [nimi]" >&2
  exit 2
}

[ "${PREFIX:-}" = "/data/data/com.termux/files/usr" ] || {
  echo "tämä skripti on tarkoitettu Termuxissa ajettavaksi" >&2; exit 3; }
[ -f "$IMPLANT_SRC" ] || { echo "implant.py puuttuu: $IMPLANT_SRC" >&2; exit 4; }
[ $# -ge 2 ] || usage

C2_URL="${1%/}"
BOOTSTRAP="$2"
LABEL="${3:-$(getprop ro.product.model 2>/dev/null || echo android)}"

echo "[+] päivitetään paketit"
pkg update -y >/dev/null 2>&1 || true
pkg install -y python termux-api >/dev/null

echo "[+] kirjoitetaan $TMX_DIR"
mkdir -p "$TMX_DIR" "$HOME/.termux/boot"
install -m 700 "$IMPLANT_SRC" "$TMX_DIR/implant.py"

umask 077
cat > "$TMX_DIR/config.json" <<JSON
{
  "url": "$C2_URL",
  "bootstrap": "$BOOTSTRAP",
  "label": "$LABEL",
  "poll_wait": 25
}
JSON

cat > "$HOME/.termux/boot/tmx-start.sh" <<BOOT
#!/data/data/com.termux/files/usr/bin/sh
termux-wake-lock 2>/dev/null
while true; do
  $PYTHON "\$HOME/.tmx/implant.py" --config "\$HOME/.tmx/config.json" --state "\$HOME/.tmx/state.json" >> "\$HOME/.tmx/implant.log" 2>&1
  sleep 5
done
BOOT
chmod 700 "$HOME/.termux/boot/tmx-start.sh"

echo "[+] käynnistetään"
pkill -f "$TMX_DIR/implant.py" 2>/dev/null || true
nohup "$HOME/.termux/boot/tmx-start.sh" >/dev/null 2>&1 &
sleep 3

cat <<INFO

[+] asennettu.
    loki      $TMX_DIR/implant.log
    asetukset $TMX_DIR/config.json
    istunto   $TMX_DIR/state.json

[!] Käynnistys uudelleenkäynnistyksen jälkeen vaatii Termux:Boot-sovelluksen
    (F-Droid) ja sen kerran avaamisen. Ilman sitä implantti käynnistyy vasta
    kun avaat Termuxin ja ajat: ~/.termux/boot/tmx-start.sh
[!] Poista akun optimointi Termuxilta, muuten Android tappaa prosessin.
INFO

tail -n 5 "$TMX_DIR/implant.log" 2>/dev/null || true
