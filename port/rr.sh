#!/bin/bash
S0=${ST:-st}; bash runt.sh "$@" > /tmp/rr${ST}.log 2>&1
grep "T per flip" /tmp/rr${ST}.log; H=$S0/h.log
PC=$(grep '^CPU=' $H | tail -1 | sed 's/CPU=.\([0-9a-f]*\).*/\1/'); eval $(grep "^TRAP" /tmp/rr${ST}.log | awk '{print "TR="$2" MI="$4" DO="$6}')
M=$(grep -A2 '^> m' $H | grep -v '^>\|^--')
if grep -q "undefined\|Error" /tmp/rr${ST}.log; then echo "*** TEST DID NOT BUILD ***"; exit; fi; if [ -z "$M" ]; then echo "*** NO RESULT ***"; tail -3 $H; exit; fi
echo "flips: $((16#$(echo "$M" | sed -n 3p | cut -c47-57 | tr -d ' ')))  $(grep '^CPU=' $H | tail -1 | cut -c1-24)"
N=$((16#$PC))
if [ $N = $((16#$TR)) ]; then echo "TRAP"; echo "$M" | head -2; Q=$(echo "$M" | sed -n 2p | cut -c11-15| tr -d ' '); W=$(echo "$M" | sed -n 1p | cut -c23-46);echo "$W"; echo "$M" > /tmp/m.$S0; grep -A8 "^> r" $H | tail -9
elif [ $N = $((16#$DO)) ]; then echo "*** PASS ***"; else echo MISMATCH; S=$1;R=$3;shift 3; bash cmp.sh $S $R "$@"; fi
