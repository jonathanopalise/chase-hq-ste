export NOPF=1; export WDEF="--defsym WIDE=1 --defsym WNOC=1 --defsym HUD=1 --defsym NAT=1 --defsym NATS=1"; bash many.sh; grep -h "Error:" /tmp/rrstz*.log | sort | uniq -c | head
