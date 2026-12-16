#!/bin/bash

count=0

echo "Вводите числа:"

while true; do
	read num
	if ! [[ "$num" =~ ^-?[0-9]+$ ]]; then
		echo "Это не целое число"
		continue
	fi

	count=$((count + 1))
	if [ $((num % 2)) -eq 0 ]; then
		echo "Введено четное число: $num"
		break
	fi
done

echo "Всего чисел: $count"

