#!/bin/bash
# Runs on the Windows PC (Git Bash), started by run_linux.sh: GameMaker's asset compiler for Linux, packed with the runner
# of the runtime into lx.tar. Never touches GameMaker's own folders: it only reads the runtime and the licence.
set -e
W="$(cd "$(dirname "$0")/.." && pwd)"; GN=GMWater; G=$W/src/${GN}_gml
RT=$(ls -d /c/ProgramData/GameMakerStudio2/Cache/runtimes/runtime-2024.14.4.268 | tail -1); R=$(cygpath -w "$RT")
U=$(cygpath -w "$(dirname "$(ls "$APPDATA"/GameMakerStudio2/*/licence.plist | head -1)")")
mkdir -p $W/{c,o,pkg/assets}; export MSYS2_ARG_CONV_EXCL='*'
C=$(cygpath -w $W/c); O=$(cygpath -w $W/o); P=$(cygpath -w $G/$GN.yyp)
printf '[Linux]\r\nMachineType="x86_64"\r\n' > $W/o/options.ini; cp $W/o/options.ini $W/options.ini
A=(/c /mv=1 /zpex /iv=0 /rv=0 /bv=0 /j=4 "/gn=$GN" "/td=$C" "/cd=$C" "/rtp=$R" "/zpuf=$U" /prefabs= /projecttool= /m=linux /tgt=128 /nodnd /cfg=Default "/o=$O" /sh=True "/optionsini=$O\\options.ini" /cvm "/baseproject=$R\\BaseProject\\BaseProject.yyp" "$P")
X="$RT/bin/assetcompiler/windows/x64/GMAssetCompiler.exe"
"$X" "${A[@]}" "/preprocess=$C" > $W/pre.log 2>&1 || { tail -30 $W/pre.log; exit 1; }
"$X" "${A[@]}" /bt=exe /rt=vm /arch=64 > $W/compile.log 2>&1 || { grep -a -i error $W/compile.log | head -30; exit 1; }
grep -a -q "Error :" $W/compile.log && { grep -a "Error :" $W/compile.log | head -20; exit 1; }
cp -r $W/o/. $W/pkg/assets/; [ -f $W/pkg/assets/$GN.unx ] && mv $W/pkg/assets/$GN.unx $W/pkg/assets/game.unx
Z="$RT/linux/runner.zip"; [ -f "$Z" ] || Z="$W/../linux_runner.zip" # a runtime without the Linux module: run_linux.sh copies it
unzip -q -o "$Z" -d $W/pkg; mv $W/pkg/runner $W/pkg/$GN
tar -C $W/pkg -cf $W/lx.tar .; echo compiled
