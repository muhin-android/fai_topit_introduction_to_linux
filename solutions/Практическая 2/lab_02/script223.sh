#!/bin/bash

result=""

echo "Вводите строки (для завершения введите q):"

while true;  do
	read line
	if [ "$line" = "q" ]; then
		break
	fi
	result="$result$line"
done

echo "Результат: $result"
