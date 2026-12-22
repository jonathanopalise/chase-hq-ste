# fps.sh srcdir script polls seed env: average VBLs per frame between VBL 300 and 6300
sed "s#cp st/\*.s st/\*.py st/\*.ld#cp $1/*.s $1/*.py $1/*.ld#; s#/tmp/rt\$O#/tmp/rtf\$O#" shot.sh > ./shotf.tmp.sh
bash ./shotf.tmp.sh f_$(basename $1) $2 $3 $4 "300 6300" "${@:5}" | awk '/^vbl/{f[$2]=$6} END{printf "%.2f VBL/frame = %.2f fps\n",6000/(f[6300]-f[300]),50*(f[6300]-f[300])/6000}'
