#!/bin/sh
# Descarga miniaturas a una caché local (en lotes de 8 a la vez).
# Uso: fetch-thumbs.sh DIRECTORIO USER_AGENT id=url [id=url ...]
dir="$1"
ua="$2"
shift 2
mkdir -p "$dir"
# Borra miniaturas con más de 14 días
find "$dir" -type f -mtime +14 -delete 2>/dev/null

n=0
for item in "$@"; do
    id="${item%%=*}"
    url="${item#*=}"
    if [ ! -s "$dir/$id" ]; then
        ( curl -sfL -m 30 -A "$ua" -o "$dir/.$id.tmp" "$url" && mv -f "$dir/.$id.tmp" "$dir/$id" ) &
        n=$((n + 1))
        if [ $((n % 8)) -eq 0 ]; then wait; fi
    fi
done
wait
exit 0
