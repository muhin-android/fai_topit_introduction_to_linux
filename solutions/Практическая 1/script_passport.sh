#!/bin/bash

# Шаг 1. Сбор данных
mkdir -p PASSPORT/log PASSPORT/tmp

date > PASSPORT/tmp/date.tmp
hostname > PASSPORT/tmp/hostname.tmp
whoami > PASSPORT/tmp/user.tmp
who > PASSPORT/tmp/who.tmp
pwd > PASSPORT/tmp/pwd.tmp
ls -la > PASSPORT/tmp/ls.tmp

# Шаг 2. Формирование отчёта
{
    echo "=== Информация о системе ==="
    cat PASSPORT/tmp/date.tmp
    cat PASSPORT/tmp/hostname.tmp

    echo "=== Информация о пользователе ==="
    cat PASSPORT/tmp/user.tmp
    cat PASSPORT/tmp/who.tmp

    echo "=== Текущий каталог ==="
    cat PASSPORT/tmp/pwd.tmp

    echo "=== Список файлов ==="
    cat PASSPORT/tmp/ls.tmp
} > PASSPORT/passport.txt

# Шаг 3. Логирование
echo "Скрипт был запущен: $(date)" >> PASSPORT/log/report.log

# Удаление временных файлов
find PASSPORT -name "*.tmp" -type f -delete