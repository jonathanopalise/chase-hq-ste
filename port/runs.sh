mkdir -p t
r(){ n=$1;shift; env "$@" timeout 400 ./trace snap.bin t/$n $S $P $R > t/$n.log 2>&1; }
S=0 P=5000 R=1 r a0 X=1 &
S=8 P=3000 R=1 r a8 X=1; wait
S=9 P=7000 R=3 r a9 X=1 &
S=3 P=9000 R=4 r a3 CHEAT=1; wait
S=4 P=7000 R=5 r a4 X=1 &
S=5 P=12000 R=6 r a5 CHEAT=1; wait
for s in 1 2 3 4 5; do S=1 P=15000 R=1$s r c$s CHEAT=1 ONEHIT=1 STAGE=$s TURBO=1 & S=3 P=9000 R=2$s r d$s STAGE=$s ; wait; done
echo done > t/DONE
