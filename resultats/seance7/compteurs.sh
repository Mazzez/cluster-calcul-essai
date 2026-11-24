# seance 7 - carte du reseau du cluster : vitesse, duplex et compteurs d'erreurs, en une ligne
i=$(ip -o -4 addr show 2> /dev/null | awk '$4 ~ /^172\.20\.0\./ { print $2; exit }')
s=/sys/class/net/$i
printf 'carte=%s vitesse=%s duplex=%s' "${i:-?}" "$(cat "$s/speed" 2> /dev/null || echo '?')" "$(cat "$s/duplex" 2> /dev/null || echo '?')"
for k in rx_errors rx_crc_errors rx_frame_errors rx_dropped rx_missed_errors tx_errors tx_dropped tx_carrier_errors collisions; do
  printf ' %s=%s' "$k" "$(cat "$s/statistics/$k" 2> /dev/null || echo 0)"
done
echo
