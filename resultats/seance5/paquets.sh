dpkg-query -W -f='${Status}\t${Package}\t${Version}\t${Architecture}\n' | awk -F'\t' '$1 == "install ok installed" { print $2 "\t" $3 "\t" $4 }'
