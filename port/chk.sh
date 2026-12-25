# chk.sh "script polls seed env": old and new stretch routine side by side
cd "$(dirname "$0")"; python3 mkchk.py; O=chk_$1$2$3; TMO=${TMO:-200}
sed "s#cp st/\*.s st/\*.py st/\*.ld#cp st_x/*.s st_x/*.py st_x/*.ld#" shot.sh > shotck.sh
MEM=4 TMO=$TMO TR="--defsym TRIP=1 --defsym CSPRT=0x1c0000" bash shotck.sh $O $1 $2 $3 "${V:-2000}" "${@:4}" | tail -4
cd $O; python3 - <<'P'
import glob
sy={l.split()[2]:int(l.split()[0],16) for l in open('t.sym') if len(l.split())==3}
for f in glob.glob('r[0-9]*.bin'):
    d=open(f,'rb').read();g=lambda n:int.from_bytes(d[sy[n]:sy[n]+4],'big')
    print(f,'stretches',g('DBN'),'same',g('DBT'),'trap',hex(g('TRAPINF')))
P
