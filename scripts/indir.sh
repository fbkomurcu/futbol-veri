#!/usr/bin/env bash
# football-data.co.uk dosyalarını data/ klasörüne indirir.
# Bozuk/boş/HTML dosya gelirse eskisinin üstüne yazmaz.
set -u
SEZON="${SEZON:-2627}"
ANA="E0 E1 E2 E3 EC SC0 SC1 SC2 SC3 D1 D2 I1 I2 SP1 SP2 F1 F2 N1 B1 P1 T1 G1"
EK="ARG AUT BRA CHN DNK FIN IRL JPN MEX NOR POL ROU RUS SWE SWZ USA"
BASE="https://football-data.co.uk"
mkdir -p data
tmp="$(mktemp -d)"; hata=0; guncel=0
indir() { # $1 url  $2 hedef  $3 beklenen ilk sütun
  if curl -sSLf --retry 3 --retry-delay 5 -m 60 -A "Mozilla/5.0" -o "$tmp/f" "$1"; then
    bas="$(head -c 300 "$tmp/f" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//' | head -1)"
    if [[ "$bas" == "$3"* ]] && [ "$(wc -l < "$tmp/f")" -ge 2 ]; then
      if ! cmp -s "$tmp/f" "$2"; then mv "$tmp/f" "$2"; guncel=$((guncel+1)); fi
    else echo "GEÇERSİZ: $1"; hata=$((hata+1)); fi
  else echo "İNMEDİ: $1"; hata=$((hata+1)); fi
}
for d in $ANA; do indir "$BASE/mmz4281/$SEZON/$d.csv" "data/${d}_${SEZON}.csv" "Div"; done
for c in $EK;  do indir "$BASE/new/$c.csv" "data/$c.csv" "Country"; done
indir "$BASE/fixtures.csv" "data/fixtures.csv" "Div"
son="$(tail -q -n1 data/*_${SEZON}.csv | cut -d, -f2 | awk -F/ '{print $3"-"$2"-"$1}' | sort | tail -1)"
{
  echo "{"
  echo "  \"guncelleme_utc\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\","
  echo "  \"son_mac\": \"$son\","
  echo "  \"sezon\": \"$SEZON\","
  echo "  \"dosyalar\": ["
  first=1
  for f in data/*.csv; do
    [ $first -eq 1 ] || echo ","
    first=0
    printf '    {"ad": "%s", "boyut": %s, "sha256": "%s"}' "$(basename "$f")" "$(stat -c %s "$f")" "$(sha256sum "$f" | cut -d' ' -f1)"
  done
  echo ""
  echo "  ]"
  echo "}"
} > data/bilgi.json
echo "güncellenen: $guncel, hata: $hata, son maç: $son"
rm -rf "$tmp"
