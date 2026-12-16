#!/bin/bash

set -o pipefail

REPORT="${1:-PASSPORT/inventory.txt}"
LOG_FILE="PASSPORT/log/report.log"
TMP_DIR=""

usage() {
    echo "Использование: $0 [путь_к_отчёту]"
    echo "По умолчанию: PASSPORT/inventory.txt"
    echo "Ключ -h: показать справку."
}

die() {
    echo "Ошибка: $*" >&2
    exit 1
}

cleanup() {
    if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
        rm -rf -- "$TMP_DIR"
    fi
}

check_tool() {
    local tool="$1" package="$2"
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Предупреждение: нет утилиты $tool. Установите пакет $package." >&2
    fi
}

as_root() {
    if [[ "$EUID" -eq 0 ]]; then
        "$@"
    else
        sudo "$@"
    fi
}

check_privileges() {
    if [[ "$EUID" -eq 0 ]]; then
        PRIVILEGE_MODE="root"
    elif id -nG "$USER" | tr ' ' '\n' | grep -qx sudo && sudo -v; then
        PRIVILEGE_MODE="sudo"
    else
        die "запустите скрипт от root или пользователя группы sudo с рабочим sudo"
    fi
}

write_section() {
    local title="$1" source_file="$2"
    {
        echo
        echo "## $title"
        echo
        if [[ -s "$source_file" ]]; then
            cat "$source_file"
        else
            echo "Нет данных."
        fi
    } >> "$REPORT"
}

log_run() {
    printf '%s format=v3 report=%s user=%s mode=%s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" "$REPORT" "$USER" "$PRIVILEGE_MODE" >> "$LOG_FILE"
}

get_last_login() {
    local username="$1" result=""

    if command -v lastlog2 >/dev/null 2>&1; then
        result=$(as_root lastlog2 -u "$username" 2>/dev/null | tail -n 1)
    elif command -v lslogins >/dev/null 2>&1; then
        result=$(as_root lslogins -u "$username" -o USER,LAST-LOGIN 2>/dev/null | tail -n 1)
    fi

    if [[ -z "$result" ]] || echo "$result" | grep -qiE 'never logged in|unknown|n/a|нет данных'; then
        echo "нет данных"
    else
        echo "$result"
    fi
}

collect_users() {
    local username uid groups last_login password_date
    : > "$TMP_DIR/users.tmp"

    while IFS=: read -r username _ uid _ _ _ _; do
        if [[ "$uid" -ge 1000 || "$username" == "root" ]]; then
            groups=$(id -nG "$username" 2>/dev/null || echo "нет данных")
            last_login=$(get_last_login "$username")

            password_date=$(as_root chage -l "$username" 2>/dev/null |
                LC_ALL=C awk -F: '/Last password change/ {
                    sub(/^[ \t]+/, "", $2)
                    print $2
                    found=1
                }
                END {
                    if (!found) print "нет данных"
                }')

            {
                echo "Пользователь: $username"
                echo "UID: $uid"
                echo "Группы: $groups"
                echo "Последний вход: $last_login"
                echo "Последняя смена пароля: ${password_date:-нет данных}"
                echo
            } >> "$TMP_DIR/users.tmp"
        fi
    done < <(getent passwd)
}

collect_sshd() {
    local effective

    if ! effective=$(as_root sshd -T 2>/dev/null); then
        echo "Не удалось получить эффективные параметры sshd." > "$TMP_DIR/sshd.tmp"
        return
    fi

    {
        echo "Эффективные параметры sshd:"
        echo "$effective" | grep -E '^(permitrootlogin|port|logingracetime|maxauthtries|passwordauthentication|pubkeyauthentication) '
        echo
        echo "Строки конфигурации, явно содержащие эти параметры:"
        as_root grep -RniE '^[[:space:]]*(PermitRootLogin|Port|LoginGraceTime|MaxAuthTries|PasswordAuthentication|PubkeyAuthentication)[[:space:]]' \
            /etc/ssh/sshd_config /etc/ssh/sshd_config.d 2>/dev/null || true
    } > "$TMP_DIR/sshd.tmp"
}

collect_top_processes() {
    ps -eo pid,ppid,user,%mem,cmd --sort=-%mem | head -n 6 > "$TMP_DIR/top.tmp"
}

collect_suspicious_users() {
    {
        echo "Пользователи с пустым полем пароля в /etc/shadow:"
        as_root awk -F: '($2 == "") {print $1}' /etc/shadow

        echo
        echo "Пользователи с UID 0, кроме root:"
        getent passwd | awk -F: '($3 == 0 && $1 != "root") {print $1}'
    } > "$TMP_DIR/suspicious.tmp"
}

collect_suid() {
    as_root find /usr/bin /usr/sbin -type f -perm -4000 -printf '%M %u %g %p\n' 2>/dev/null \
        > "$TMP_DIR/suid.tmp"
}

main() {
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
        usage
        exit 0
    fi

    [[ "$#" -le 1 ]] || die "слишком много аргументов"

    check_privileges

    mkdir -p "$(dirname "$REPORT")" PASSPORT/log || die "не удалось создать каталоги"

    TMP_DIR=$(mktemp -d) || die "не удалось создать временный каталог"

    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    check_tool lscpu util-linux
    check_tool dmidecode dmidecode
    check_tool lspci pciutils
    check_tool sshd openssh-server
    check_tool chage passwd

    date > "$TMP_DIR/host.tmp"
    hostname >> "$TMP_DIR/host.tmp"

    whoami > "$TMP_DIR/who.tmp"
    who >> "$TMP_DIR/who.tmp"

    pwd > "$TMP_DIR/dir.tmp"
    ls -la >> "$TMP_DIR/dir.tmp"

    uname -srmo > "$TMP_DIR/kernel.tmp"
    grep -E '^(PRETTY_NAME|VERSION)=' /etc/os-release > "$TMP_DIR/os.tmp"

    if command -v lscpu >/dev/null 2>&1; then
        lscpu > "$TMP_DIR/cpu.tmp"
    else
        echo "Утилита lscpu не установлена" > "$TMP_DIR/cpu.tmp"
    fi

    grep '^MemTotal:' /proc/meminfo > "$TMP_DIR/memory.tmp"

    if command -v dmidecode >/dev/null 2>&1; then
        as_root dmidecode -t baseboard > "$TMP_DIR/board.tmp" 2>&1
        as_root dmidecode -t bios > "$TMP_DIR/bios.tmp" 2>&1
    else
        echo "Утилита dmidecode не установлена" > "$TMP_DIR/board.tmp"
        echo "Утилита dmidecode не установлена" > "$TMP_DIR/bios.tmp"
    fi

    if command -v lspci >/dev/null 2>&1; then
        lspci -nn > "$TMP_DIR/pci.tmp"
    else
        echo "Утилита lspci не установлена" > "$TMP_DIR/pci.tmp"
    fi

    collect_users
    collect_sshd
    collect_top_processes
    collect_suspicious_users
    collect_suid

    {
        echo "# Системный паспорт"
        echo
        echo "Дата формирования: $(date)"
        echo "Режим запуска: $PRIVILEGE_MODE"
    } > "$REPORT"

    write_section "Информация о хосте" "$TMP_DIR/host.tmp"
    write_section "Информация о пользователе" "$TMP_DIR/who.tmp"
    write_section "Информация о каталоге" "$TMP_DIR/dir.tmp"
    write_section "Информация о ядре Linux" "$TMP_DIR/kernel.tmp"
    write_section "Информация об операционной системе" "$TMP_DIR/os.tmp"
    write_section "Информация о процессоре и кэшах" "$TMP_DIR/cpu.tmp"
    write_section "Информация об оперативной памяти" "$TMP_DIR/memory.tmp"
    write_section "Информация о материнской плате" "$TMP_DIR/board.tmp"
    write_section "Информация о BIOS" "$TMP_DIR/bios.tmp"
    write_section "Информация об устройствах PCI" "$TMP_DIR/pci.tmp"
    write_section "Пользователи" "$TMP_DIR/users.tmp"
    write_section "Параметры sshd" "$TMP_DIR/sshd.tmp"
    write_section "Топ-5 процессов по памяти" "$TMP_DIR/top.tmp"
    write_section "Подозрительные учётные записи" "$TMP_DIR/suspicious.tmp"
    write_section "Файлы с SUID" "$TMP_DIR/suid.tmp"

    log_run

    echo "Отчёт создан: $REPORT"
    echo "Запуск записан в: $LOG_FILE"
}

main "$@"