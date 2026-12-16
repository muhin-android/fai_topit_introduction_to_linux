#!/bin/bash

if [ "$#" -ne 3 ]; then
	echo "Ошибка: аргумента должно быть ровно 3"
	exit 1
fi

file=$1
mode=$2
lines=$3

if [ "$mode" = "h" ]; then
	head -n "$lines" "$file" 2>/dev/null
elif [ "$mode" = "t" ]; then
	tail -n "$lines" "$file" 2>/dev/null
else
	echo "Ошибка: второй аргумент должен быть 'h' или 't'"
	exit 1
fi
