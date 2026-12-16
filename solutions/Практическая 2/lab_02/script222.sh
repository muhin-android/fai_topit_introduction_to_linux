#!/bin/bash

if [ "$#" -ne 3 ]; then
	echo "Ошибка: Передайте ровно 3 аргумента"
	exit 1
fi

a=$1
b=$2
c=$3

max=$a

if [ "$b" -gt "$max" ]; then
	max=$b
fi

if [ "$c" -gt "$max" ]; then
	max=$c
fi

echo "Максимальное число: $max"
