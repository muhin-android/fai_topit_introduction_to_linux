#!/bin/bash

if [ "$#" -ne 2 ]; then
	echo "Ошибка: Передайте ровно 2 строки в параметрах!"
	exit 1
fi

if [ "$1" = "$2" ]; then
	echo "Строки равны."
else
	echo "Строки не равны."
fi
