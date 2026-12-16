#!/bin/bash

for prog in nano vi links; do
	if ! which $prog > /dev/null 2>&1; then
		echo "Ошибка: программа '$prog' не установлена"
		exit 1
	fi
done

while true; do
	echo "		Выберите	"
	echo "1. Запустить редактор nano"
	echo "2. Запустить редактор vi"
	echo "3. Запустить браузер links"
	echo "4.Выход"
	echo -n "Выберите пункт (1-4): "
	read choice

	if [ "$choice" = "1" ]; then
		nano
	elif [ "$choice" = "2" ]; then
		vi
	elif [ "$choice" = "3" ]; then
		links wikipedia.org
	elif [ "$choice" = "4" ]; then
		exit 0
	else
		echo "Ошибка"
	fi
done
