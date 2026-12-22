export WDEF="--defsym WIDE=1 --defsym WNOC=1 --defsym HUD=1"; bash many.sh; grep -h "Error:" /tmp/rrstz*.log | sort | uniq -c | head
