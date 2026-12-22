# many.sh "name script polls seed env..." lines from stdin, 2 parallel
i=0; while read -r n a; do rm -rf stz$n; mkdir stz$n; cp st/*.s st/*.py st/*.ld stz$n/; (ST=stz$n TMO=${TMO:-300} bash rr.sh $a > out.$n 2>&1; echo "== $n: $(head -${NL:-9} out.$n | tr '\n' '|' | cut -c1-600)"; rm -f stz$n/T.PRG stz$n/o*) & i=$((i+1)); [ $((i%2)) = 0 ] && wait; done; wait
