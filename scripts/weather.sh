#!/bin/sh
# Weather via met.no API (Norwegian Meteorological Institute)
# USAGE: weather.sh <city>
# Supported: oslo, tromsø/tromso, bergen, trondheim, stavanger

CACHE="$HOME/.cache/weather_cache"
mkdir -p "$HOME/.cache"

# A forecast under 25 minutes old is good enough. strip runs this again on
# every SIGURG (a volume key, a new network), and met.no asks clients not
# to fetch more often than they must.
if [ -n "$(find "$CACHE" -mmin -25 2>/dev/null)" ]; then
    cat "$CACHE"
    exit 0
fi

# Map city to lat/lon
case "${1:-oslo}" in
    oslo)       LAT=59.91; LON=10.75 ;;
    tromsø|tromso) LAT=69.65; LON=18.96 ;;
    bergen)     LAT=60.39; LON=5.32 ;;
    trondheim)  LAT=63.43; LON=10.39 ;;
    stavanger)  LAT=58.97; LON=5.73 ;;
    *)          LAT=59.91; LON=10.75 ;;
esac

RESULT=$(curl --connect-timeout 3 --max-time 5 -s \
    -H "User-Agent: conky-weather/1.0 g@isene.com" \
    "https://api.met.no/weatherapi/locationforecast/2.0/compact?lat=${LAT}&lon=${LON}" 2>/dev/null \
| python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    ts = data['properties']['timeseries'][0]
    d = ts['data']['instant']['details']
    s = ts['data']['next_1_hours']['summary']['symbol_code']
    s = s.replace('_', ' ').replace('night', '').replace('day', '').strip().title()
    print(f\"{d['air_temperature']:.0f}°C {s}\")
except:
    pass
" 2>/dev/null)

if [ -n "$RESULT" ]; then
    echo "$RESULT" > "$CACHE"
    echo "$RESULT"
elif [ -f "$CACHE" ]; then
    cat "$CACHE"
else
    echo "..."
fi
