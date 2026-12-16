#!/bin/bash
mkdir -p PASSPORT/log PASSPORT/tmp
date > PASSPORT/tmp/host.tmp
hostname >> PASSPORT/tmp/host.tmp
whoami > PASSPORT/tmp/who.tmp
who >> PASSPORT/tmp/who.tmp
pwd > PASSPORT/tmp/dir.tmp
ls -la>> PASSPORT/tmp/dir.tmp
uname -srmo > PASSPORT/tmp/kernel.tmp
grep -E '^(PRETTY_NAME|VERSION)=' /etc/os-release > PASSPORT/tmp/os.tmp
if command -v lscpu >/dev/null 2>&1; then
	lscpu > PASSPORT/tmp/cpu.tmp
else
	echo "Утилита lscpu не установлена" > PASSPORT/tmp/cpu.tmp
fi

grep '^MemTotal:' /proc/meminfo > PASSPORT/tmp/memory.tmp
if command -v dmidecode >/dev/null 2>&1; then
	dmidecode -t baseboard > PASSPORT/tmp/board.tmp 2>&1
	dmidecode -t bios > PASSPORT/tmp/bios.tmp 2>&1
else
	echo "Утилита dmidecode не установлена" > PASSPORT/tmp/board.tmp
	echo "Утилита dmidecode не установлена" > PASSPORT/tmp/bios.tmp
fi
if command -v lspci >/dev/null 2>&1; then
	lspci -nn > PASSPORT/tmp/pci.tmp
else
	echo "Утилита lspci не установлена" > PASSPORT/tmp/pci.tmp
fi
echo "Информация о хосте" > PASSPORT/passport.txt
cat PASSPORT/tmp/host.tmp >> PASSPORT/passport.txt
echo "Информация о пользователе" >> PASSPORT/passport.txt
cat PASSPORT/tmp/who.tmp >> PASSPORT/passport.txt
echo "Информация о каталоге" >> PASSPORT/passport.txt
cat PASSPORT/tmp/dir.tmp >> PASSPORT/passport.txt
echo "Информация о ядре Linux" >> PASSPORT/passport.txt
cat PASSPORT/tmp/kernel.tmp >> PASSPORT/passport.txt
echo "Информация об операционной системе" >> PASSPORT/passport.txt
cat PASSPORT/tmp/os.tmp >> PASSPORT/passport.txt
echo "Информация о процессоре и кешах" >> PASSPORT/passport.txt
cat PASSPORT/tmp/cpu.tmp >> PASSPORT/passport.txt
echo "Информация об оперативной памяти" >> PASSPORT/passport.txt
cat PASSPORT/tmp/memory.tmp >> PASSPORT/passport.txt
echo "Информация о материнской плате" >> PASSPORT/passport.txt
cat PASSPORT/tmp/board.tmp >> PASSPORT/passport.txt
echo "Информация о BIOS" >> PASSPORT/passport.txt
cat PASSPORT/tmp/bios.tmp >> PASSPORT/passport.txt
echo "Информация об устройствах PCI" >> PASSPORT/passport.txt
cat PASSPORT/tmp/pci.tmp >> PASSPORT/passport.txt

echo "Скрипт был запущен: $(date)" >> PASSPORT/log/report.log
find PASSPORT -name "*.tmp" -delete
