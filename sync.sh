#!/bin/sh
# Ein Add-on je Mandant: haben/ ist die Vorlage, haben2/, haben3/, … sind Kopien mit eigenem Namen, Slug und Port.
#
#   ./sync.sh        Kopien nach einer Änderung an haben/ abgleichen
#   ./sync.sh 6      zusätzlich Kopien bis haben6/ anlegen
#
# Danach committen und pushen; Home Assistant zeigt neue Mandanten nach „Nach Updates suchen“ im Add-on-Store.
set -eu
cd "$(dirname "$0")"

bis=${1:-1}
n=2
while [ "$n" -le "$bis" ]; do mkdir -p "haben$n"; n=$((n + 1)); done

for dir in haben[0-9]*; do
  [ -d "$dir" ] || continue
  n=${dir#haben}
  cp haben/Dockerfile haben/run.sh haben/DOCS.md "$dir/"
  # Port 3000 für haben/, 3001 für haben2/ usw.
  sed -e "s/^name: Haben$/name: Haben $n/" \
      -e "s/^slug: haben$/slug: haben$n/" \
      -e "s|^  3000/tcp: 3000$|  3000/tcp: $((2999 + n))|" \
      haben/config.yaml > "$dir/config.yaml"
  echo "$dir: Port $((2999 + n))"
done
