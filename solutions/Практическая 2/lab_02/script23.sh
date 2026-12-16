#!/bin/bash

do_math() {
	local iterations=500
	for (( i=1; i<=iterations; i++ )); do
		echo "scale=10; 12345.67891 * 98765.43219" | bc > /dev/null
	done
}

echo "Запуск теста проиводительности..."
start_time=$(date +%s%N)
do_math
end_time=$(date +%s%N)

elapsed_ns=$((end_time - start_time))
elapsed_sec=$(echo "scale=6; $elapsed_ns / 1000000000" | bc)
total_ops=500
flops=$(echo "scale=2; $total_ops / $elapsed_sec" | bc)
echo "Затраченное время: $elapsed_sec сек"
echo "Производительности: $flops FLOPS"
