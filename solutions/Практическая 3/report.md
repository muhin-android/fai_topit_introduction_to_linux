# ПРАКТИЧЕСКАЯ РАБОТА №3
## Подсистема безопасности Linux: пользователи, права, SSH, процессы

**Дисциплина:** Введение в ОС Linux  
**Выполнил:** студент группы К3141 Мухин А.А.  
**Преподаватель:** Береснев А.Д.  
**Год:** 2026

---

# ЦЕЛЬ РАБОТЫ

Освоить базовые механизмы безопасности Linux: управление пользователями и группами, настройку прав доступа к файлам и каталогам, удалённое подключение по SSH с использованием пароля и ключей, повышение привилегий с помощью `su` и `sudo`, а также наблюдение за процессами и управление их выполнением. Дополнительно требуется доработать Bash-скрипт инвентаризации системы, добавив в него проверки безопасности.

# ХОД РАБОТЫ



## Задание 1. Стенд и подключение по паролю

В первой части проверяется готовность виртуальной машины Debian к удалённому подключению. Для этого используется служба SSH, которая должна быть установлена, запущена и принимать подключения на стандартном порту 22. Для доступа с основного компьютера используется проброс порта VirtualBox: порт `55555` на хосте направляется на порт `22` виртуальной машины.

На виртуальной машине необходимо создать отдельную учётную запись студента. Затем настраиваются параметры SSH-сервера: разрешается вход root по паролю, ограничивается количество неудачных попыток аутентификации и задаётся время, отведённое на вход. После изменения конфигурации проверяется её корректность и фактические эффективные значения параметров.

С основного компьютера открываются два независимых SSH-подключения: одно от имени root, второе от имени созданного пользователя. Внутри виртуальной машины проверяются активные сеансы и сетевые соединения. Также проверяется передача файлов в обоих направлениях с помощью `scp`.

### Используемые команды

```bash
systemctl status ssh
ss -ltnp
adduser <имя_пользователя>
sshd -t
sshd -T
systemctl restart ssh
who
ss -tnp
```

Подключение с основного компьютера:

```bash
ssh -p 55555 root@127.0.0.1
ssh -p 55555 rr@127.0.0.1
```

Примеры передачи файлов ([`pr3-test.txt`](pr3-test.txt)):

```bash
scp -P 55555 "C:\Users\LECOO\Desktop\pr3-test.txt" rr@127.0.0.1:/home/rr/labs/lab_03/
scp -P 55555 rr@127.0.0.1:/etc/os-release "C:\Users\LECOO\Desktop\os-release-from-debian.txt"
```

### Конфигурация SSH

Файл конфигурации: `/etc/ssh/sshd_config`.

```text
PermitRootLogin yes
MaxAuthTries 2
LoginGraceTime 30
```

Перед перезапуском службы проверяется синтаксис конфигурации. Фактические значения параметров проверяются через `sshd -T`, поскольку на них могут влиять дополнительные файлы из `/etc/ssh/sshd_config.d/`.

### Результаты выполнения

**Активные подключения (`who` и `ss -tnp`):**

```text
[01:17:52] root ~ $ who
root     sshd pts/2   2026-11-26 01:17 (10.0.2.2)
aam-1    sshd pts/1   2026-11-26 01:02 (10.0.2.2)
root     seat0        2026-11-26 00:50
root     tty2         2026-11-26 00:50
root     seat0        2026-11-25 22:04
root     tty1         2026-11-25 22:04
rr       sshd         2026-11-25 23:13 (10.0.2.2)
[01:20:16] root ~ $ ss -tnp
State     Recv-Q     Send-Q         Local Address:Port          Peer Address:Port     Process
ESTAB     0          0                  10.0.2.15:22                10.0.2.2:55198     users:(("sshd-session",pid=4433,fd=7),("sshd-session",pid=4424,fd=7))
ESTAB     0          0                  10.0.2.15:22                10.0.2.2:58490     users:(("sshd-session",pid=1429,fd=7),("sshd-session",pid=1421,fd=7))
ESTAB     0          0                  10.0.2.15:22                10.0.2.2:53500     users:(("sshd-session",pid=3463,fd=7),("sshd-session",pid=3440,fd=7))
ESTAB     0          0                  127.0.0.1:35670            127.0.0.1:41823     users:(("sshd-session",pid=1429,fd=11))
ESTAB     0          0                  127.0.0.1:33698            127.0.0.1:23095     users:(("MainThread",pid=1268,fd=31))
ESTAB     0          0                  127.0.0.1:23095            127.0.0.1:33698     users:(("MainThread",pid=1298,fd=28))
ESTAB     0          0                  127.0.0.1:41823            127.0.0.1:35670     users:(("code-b0a88f1ae0",pid=1448,fd=11))
[01:20:25] root ~ $
```

## Задание 2. Пользователи и группы

Во второй части создаётся Bash-скрипт [`script31`](script31). Он получает два аргумента: количество пользователей и начальный номер. Для каждого номера создаётся пользователь с именем вида `uN` и учебным паролем вида `DerParolN`.

Скрипт должен проверять количество аргументов, требовать запуск от имени root и не создавать повторно уже существующие учётные записи. Для установки паролей используется `chpasswd`, который получает пары «имя:пароль» через стандартный ввод.

После запуска скрипта создаются пользователи `u1`–`u5`. Затем создаётся группа `project`, в которую включаются `u1` и `u2`. Командой `id` проверяются UID, основная группа и дополнительные группы пользователей. Сведения об учётных записях дополнительно проверяются через `getent passwd` и `getent group`.

Отдельно проверяется обновление групп после повторного входа. Если добавить пользователя в дополнительную группу, уже открытая сессия не получает новые групповые полномочия автоматически. Для применения изменений требуется создать новую пользовательскую сессию.

### Скрипт [`script31`](script31)

```bash
#!/bin/bash

if [ "$#" -ne 2 ]; then
    echo "Использование: $0 количество начальный_номер"
    exit 1
fi

if ! [[ "$1" =~ ^[0-9]+$ && "$2" =~ ^[0-9]+$ ]]; then
    echo "Ошибка: параметры должны быть числами"
    exit 1
fi

if [ "$EUID" -ne 0 ]; then
    echo "Ошибка: скрипт нужно запускать от root"
    exit 1
fi

count=$1
start=$2

for ((i=start; i<start+count; i++)); do
    username="u$i"
    password="DerParol$i"

    if id "$username" &>/dev/null; then
        echo "Пользователь $username уже существует"
    else
        adduser --disabled-password --gecos "" "$username"
        echo "$username:$password" | chpasswd
        echo "Создан пользователь $username"
    fi
done

```

### Используемые команды

```bash
./script31 5 1
groupadd project
usermod -aG project u1
usermod -aG project u2
id u1
id u2
getent passwd u1
getent group project
```

### Результаты выполнения

**Проверка пользователей и группы:**

```text
[02:03:47] root /home/rr/labs/lab_03 $ getent passwd u1 u2 u3 u4 u5
u1:x:1003:1003::/home/u1:/bin/bash
u2:x:1004:1004::/home/u2:/bin/bash
u3:x:1005:1005::/home/u3:/bin/bash
u4:x:1006:1006::/home/u4:/bin/bash
u5:x:1007:1007::/home/u5:/bin/bash
[02:05:59] root /home/rr/labs/lab_03 $ getent group project
project:x:1008:u1,u2
```

**Проверка обновления групп после повторного входа:**

Сначала пользователь `u3` был добавлен в группу `project`, после чего была проверена его текущая сессия. В уже открытой сессии новая группа не появилась, поскольку список групп определяется при входе в систему. Затем мы завершили сеанс пользователя и выполнили повторный вход. При повторной проверке командой `id` группа `project` появилась в списке дополнительных групп пользователя `u3`. Таким образом, было подтверждено, что изменения членства в группах применяются после повторного входа.

## Задание 3. Права на файлы и каталоги

В третьей части на виртуальной машине создаются каталоги `/DATA`, `/DATA/sec1`, `/DATA/sec2` и `/DATA/sec3`. Для них настраиваются права владельца, группы и остальных пользователей. Проверяется, какие действия разрешены пользователям из группы `project`, пользователям вне этой группы и отдельным учётным записям.

В каталоге `/DATA` участники группы `project` должны иметь возможность создавать, изменять и удалять файлы. Остальным пользователям предоставляется чтение. В `/DATA/sec1` используется sticky bit: все пользователи могут создавать файлы, но удалять и переименовывать чужие файлы не могут.

Для `/DATA/sec2` настраивается доступ по ролям: `u1` получает полный доступ, `u4` и `u5` — только чтение, остальные пользователи не должны иметь доступа к содержимому. В `/DATA/sec3` помещается копия редактора `nano`; в рамках задания исследуется действие специального бита SUID и его влияние на права процесса.


### Команды настройки прав

```bash
mkdir -p /DATA
chown root:project /DATA
chmod 2775 /DATA

mkdir -p /DATA/sec1
chmod 1777 /DATA/sec1

groupadd sec2read
usermod -aG sec2read u4
usermod -aG sec2read u5
mkdir -p /DATA/sec2
chown u1:sec2read /DATA/sec2
chmod 2750 /DATA/sec2

mkdir -p /DATA/sec3
cp "$(command -v nano)" /DATA/sec3/nano
chown u1:root /DATA/sec3/nano
chmod 4755 /DATA/sec3/nano
```

### Проверка доступа

```bash
u1@debian-pc:~$ umask 0002
u1@debian-pc:~$ echo "File created by u1" > /DATA/test-u1.txt
u1@debian-pc:~$ cat /DATA/test-u1.txt
File created by u1
u1@debian-pc:~$ echo "Modified by u1" >> /DATA/test-u1.txt
u1@debian-pc:~$ exit
u4@debian-pc:~$ cat /DATA/test-u1.txt
File created by u1
Modified by u1
u4@debian-pc:~$ echo "Test" >> /DATA/test-u1.txt
-bash: /DATA/test-u1.txt: Отказано в доступе

u1@debian-pc:~$ echo "File from u1" > /DATA/sec1/u1.txt
u3@debian-pc:~$ echo "File from u3" > /DATA/sec1/u3.txt
u3@debian-pc:~$ rm /DATA/sec1/u1.txt
rm: невозможно удалить '/DATA/sec1/u1.txt': Операция не позволена
u3@debian-pc:~$ rm /DATA/sec1/u3.txt

u1@debian-pc:~$ umask 0027
echo "Secret data" > /DATA/sec2/example.txt
u1@debian-pc:~$ ls -l /DATA/sec2/example.txt
-rw-r----- 1 u1 sec2read 12 дек 16 02:31 /DATA/sec2/example.txt
u4@debian-pc:~$ cat /DATA/sec2/example.txt
Secret data
u4@debian-pc:~$ echo "New data" >> /DATA/sec2/example.txt
-bash: /DATA/sec2/example.txt: Отказано в доступе
u5@debian-pc:~$ cat /DATA/sec2/example.txt
Secret data
u3@debian-pc:~$ ls /DATA/sec2
ls: невозможно открыть каталог '/DATA/sec2': Отказано в доступе


u3@debian-pc:~$ /DATA/sec3/nano /DATA/sec2/example.txt
Невозможно создать каталог /home/u3/.local/share/nano/: Отказано в доступе
Каталог требуется для сохранения/загрузки истории поиска или позиции курсора.
cat /DATA/sec2/example.txt
Secret data
Modified by u3 through SUID nano
```

### Результаты выполнения

```text
# Риск SUID
/home/rr/labs/lab_03 $ find /usr/bin -type f -perm -4000 -ls
   653037     88 -rwsr-xr-x   1 root     root        88568 апр 19  2025 /usr/bin/gpasswd
   653038    116 -rwsr-xr-x   1 root     root       118168 апр 19  2025 /usr/bin/passwd
   652897     20 -rwsr-xr-x   1 root     root        18816 июл 31 18:34 /usr/bin/newgrp
   653032     72 -rwsr-xr-x   1 root     root        70888 апр 19  2025 /usr/bin/chfn
   652925     72 -rwsr-xr-x   1 root     root        72072 июл 31 18:34 /usr/bin/mount
   653034     52 -rwsr-xr-x   1 root     root        52936 апр 19  2025 /usr/bin/chsh
   652927     56 -rwsr-xr-x   1 root     root        55688 июл 31 18:34 /usr/bin/umount
   656842     84 -rwsr-xr-x   1 root     root        84360 июл 31 18:34 /usr/bin/su
/home/rr/labs/lab_03 $ find /usr/bin -name passwd -perm -4000 -ls
   653038    116 -rwsr-xr-x   1 root     root       118168 апр 19  2025 /usr/bin/passwd
   
drwxrwsr-x 5 root project  4096 дек 16 02:37 /DATA
drwxrwsrwt 2 root project  4096 дек 16 02:27 /DATA/sec1
drwxr-s--- 2 u1   sec2read 4096 дек 16 02:30 /DATA/sec2
drwxrwsr-x 2 root project  4096 дек 16 02:37 /DATA/sec3
итого 4
-rw-rw-r-- 1 u1 project 13 дек 16 02:26 u1.txt
итого 4
-rw-r----- 1 u1 sec2read 45 дек 16 02:38 example.txt
итого 300
-rwsr-xr-x 1 u1 root 303960 дек 16 02:37 nano

```

## Задание 4. Аутентификация SSH по ключам

В четвёртой части на основном компьютере создаётся пара ключей Ed25519. Закрытый ключ остаётся на основном компьютере, а открытый ключ добавляется в файл `~/.ssh/authorized_keys` пользователя виртуальной машины.

Проверяется вход по ключу. После этого конфигурация SSH-сервера ужесточается: запрещается удалённый вход root, включается аутентификация по открытому ключу и отключается вход по паролю. Перед перезапуском службы проверяется синтаксис конфигурации. Рабочая SSH-сессия не закрывается до тех пор, пока новое подключение по ключу не будет успешно проверено.

### Используемые команды на основном компьютере

```bash
ssh-keygen -t ed25519
ssh-copy-id -p 55555 rr@127.0.0.1
```

Если `ssh-copy-id` недоступна, открытый ключ передаётся вручную и добавляется в `~/.ssh/authorized_keys`.

### Конфигурация SSH

```text
PermitRootLogin no
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys
PasswordAuthentication no
```

### Проверка подключения

```bash
ssh -p 55555 rr@127.0.0.1
ssh -p 55555 -o PubkeyAuthentication=no rr@127.0.0.1
```

### Результаты выполнения

```text
drwx------ 2 root root 4096 дек 16 02:52 /root/.ssh
-rw------- 1 root root 103 дек 16 02:52 /root/.ssh/authorized_keys
```

**Команда копирования [`script31`](script31) с виртуальной машины на основной компьютер:**

```bash
scp -i "$env:USERPROFILE\.ssh\id_ed25519" -P 55555 rr@127.0.0.1:/home/rr/labs/lab_03/script31 "$env:USERPROFILE\Desktop\script31"
Enter passphrase for key 'C:/Users/LECOO/.ssh/id_ed25519':
script31                                            100%  827   134.6KB/s   00:00
```

## Задание 5. su, sudo, процессы и фоновый запуск

В пятой части изучаются способы получения дополнительных привилегий и управление процессами. Сначала проверяется наличие `sudo`, затем учётная запись студента добавляется в группу `sudo`. Сравнивается поведение команд `su`, `su -` и `sudo`, в том числе различия в рабочем каталоге и переменных окружения.

Для пользователя `u1` создаётся ограниченное правило sudo: ему разрешается менять пароли других пользователей с помощью `passwd`, но запрещается менять пароль root и выполнять произвольные команды от имени root. Правило размещается в отдельном файле `/etc/sudoers.d/u1`, проверяется с помощью `visudo` и получает права `0440`.

Далее устанавливается `htop`, изучается дерево процессов и строится цепочка PID–PPID от оболочки до PID 1. На отдельном SSH-подключении запускается `sleep`, после чего исследуются сигналы SIGTERM, SIGKILL, SIGSTOP и SIGCONT.

В завершение создаётся [`script32`](script32). Он периодически записывает в лог время запуска, собственный PID и PPID. Скрипт запускается в фоне, переводится между режимами foreground и background, а затем проверяется поведение процесса после закрытия SSH-сессии — сначала без `nohup`, затем с `nohup`.

### Файл ограничений sudo

```text
[Вставить итоговое содержимое /etc/sudoers.d/u1]
```

Проверка файла:

```bash
visudo -c
chmod 0440 /etc/sudoers.d/u1
sudo -l -U u1
```

### Скрипт [`script32`](script32)

```bash
#!/bin/bash

while true
do
    echo "$(date '+%Y-%m-%d %H:%M:%S') PID=$$ PPID=$PPID" >> script32.log
    sleep 2
done
```

### Используемые команды

```bash
which sudo
usermod -aG sudo <пользователь>
sudo -l
sudo id
su
su -
apt install htop
ps -eo pid,ppid,user,stat,cmd
pstree -sp <PID>
kill -TERM <PID>
kill -KILL <PID>
kill -STOP <PID>
kill -CONT <PID>
jobs
fg
bg
nohup ./script32 &
```

### Результаты выполнения

**Сравнение `su`, `su -` и `sudo`:**

```text
- su u1 переключает пользователя, но сохраняет значительную часть окружения текущей оболочки.
- su - u1 создаёт полноценную login-сессию пользователя: меняет домашний каталог и окружение.
- sudo команда запускает конкретную команду с повышенными правами, не переключая текущую оболочку.
```

**Проверка ограничений пользователя u1:**

```text
u1@debian-pc:~$ sudo /usr/bin/passwd u2
[sudo] пароль для u1: 
Новый пароль: 
Повторите ввод нового пароля: 
passwd: пароль успешно обновлён
u1@debian-pc:~$ sudo /usr/bin/passwd root
sudo ls /root
Извините, пользователю u1 не разрешено выполнять «/usr/bin/passwd root» как root на debian-pc.
Извините, пользователю u1 не разрешено выполнять «/usr/bin/ls /root» как root на debian-pc.
u1@debian-pc:~$ sudo /usr/bin/passwd u2 root
Извините, пользователю u1 не разрешено выполнять «/usr/bin/passwd u2 root» как root на debian-pc.
```

**Цепочка PID–PPID:**

```text
    PID    PPID USER     STAT CMD
  13949   12586 rr       Ss   /bin/bash --init-file /home/rr/.vscode-server/cli/servers/Stable-b0a
systemd(1)───sh(12527)───MainThread(12531)───MainThread(12586)───bash(13949)───pstree(15082)
```


**Эксперименты с сигналами:**

```text
rr@debian-pc:~$ pgrep -a sleep
15165 sleep 180
15167 sleep 600
rr@debian-pc:~$ kill -STOP 15167
rr@debian-pc:~$ ps -o pid,ppid,user,stat,cmd -p 15167
    PID    PPID USER     STAT CMD
  15167   15118 rr       T    sleep 600
rr@debian-pc:~$ kill -CONT 15167
ps -o pid,ppid,stat,cmd -p 15167
    PID    PPID STAT CMD
  15167   15118 S    sleep 600
rr@debian-pc:~$ kill -TERM 15167
```

**Эксперимент с SIGHUP и nohup:**

```text
nohup игнорирует сигнал SIGHUP, который может отправляться процессам при завершении терминальной сессии. Поэтому процесс, запущенный через nohup, обычно продолжает работать после выхода из SSH.
```

## Задание 6. Аудит безопасности в скрипте инвентаризации

В последней части дорабатывается исходный скрипт [`script_passport.sh`](script_passport.sh), который использовался в предыдущей практической работе. Его исходная архитектура сохраняется: сначала собираются исходные данные во временные файлы, затем из них формируется итоговый отчёт, после чего выполняется запись в лог и очистка временных файлов.

В исходном скрипте уже собираются сведения о хосте, пользователе, рабочем каталоге, ядре, операционной системе, процессоре, оперативной памяти, материнской плате, BIOS и PCI-устройствах. При доработке эти этапы сохраняются, а повторяющиеся действия оформляются в функции.

В новую версию добавляются проверка привилегий, проверка наличия необходимых утилит, вывод отдельных разделов отчёта, логирование с указанием версии формата отчёта `v3`, справка по ключу `-h` и удаление временных файлов при завершении. Итоговый файл отчёта задаётся параметром; если параметр не передан, используется [`PASSPORT/inventory.txt`](PASSPORT/inventory.txt).

В отчёт добавляются сведения о пользователях, эффективных параметрах SSH-сервера, пяти процессах с наибольшим потреблением памяти, подозрительных учётных записях и файлах с установленным SUID.

### Исходный скрипт

За основу используется файл [`lab_02/script_passport.sh`](/lab_02/script_passport.sh), загруженный для этой работы. Его содержимое будет изменяться поэтапно с сохранением существующей схемы сбора, формирования отчёта, логирования и очистки.

### Итоговый скрипт [`script_passport.sh`](script_passport.sh)

```bash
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
```

### Запуск и проверка

```bash
chmod +x script_passport.sh
bash -n script_passport.sh
sudo bash script_passport.sh
```

### Сгенерированный отчёт инвентаризации [`inventory.txt`](PASSPORT/inventory.txt)

```text
# Системный паспорт

Дата формирования: Ср 16 дек 2026 04:38:20 MSK
Режим запуска: root

## Информация о хосте

Ср 16 дек 2026 04:38:19 MSK
debian-pc

## Информация о пользователе

root
rr       sshd pts/1   2026-12-16 04:18 (10.0.2.2)
rr       sshd pts/2   2026-12-16 03:53 (10.0.2.2)
rr       sshd         2026-12-16 03:46 (10.0.2.2)
root     seat0        2026-12-16 00:50
root     tty2         2026-12-16 00:50
root     seat0        2026-12-15 22:04
root     tty1         2026-12-15 22:04

## Информация о каталоге

/home/rr/labs/lab_03
итого 100
drwxrwxr-x 3 rr   rr    4096 дек 16 04:37 .
drwxrwxr-x 5 rr   rr    4096 дек 16 04:04 ..
drwxr-xr-x 3 root root  4096 дек 16 04:37 PASSPORT
-rw-rw-r-- 1 rr   rr      19 дек 16 01:48 pr3-test.txt
-rw-rw-r-- 1 rr   rr   31204 дек 16 04:24 report.md
-rwxrwxr-x 1 rr   rr     827 дек 16 02:05 script31
-rw-rw-r-- 1 rr   rr     117 дек 16 04:10 script32
-rw-rw-r-- 1 rr   rr   29315 дек 16 04:38 script32.log
-rwx--x--x 1 rr   rr    8131 дек 16 04:32 script_passport.sh

## Информация о ядре Linux

Linux 6.12.107+deb13-amd64 x86_64 GNU/Linux

## Информация об операционной системе

PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
VERSION="13 (trixie)"

## Информация о процессоре и кэшах

Architecture:                            x86_64
CPU op-mode(s):                          32-bit, 64-bit
Address sizes:                           48 bits physical, 48 bits virtual
Byte Order:                              Little Endian
CPU(s):                                  1
On-line CPU(s) list:                     0
Vendor ID:                               AuthenticAMD
Model name:                              AMD Ryzen 7 H 255 w/ Radeon 780M Graphics
CPU family:                              25
Model:                                   117
Thread(s) per core:                      1
Core(s) per socket:                      1
Socket(s):                               1
Stepping:                                2
BogoMIPS:                                7585,87
Flags:                                   fpu vme de pse tsc msr pae mce cx8 apic sep mtrr pge mca cmov pat pse36 clflush mmx fxsr sse sse2 ht syscall nx mmxext fxsr_opt rdtscp lm constant_tsc rep_good nopl xtopology nonstop_tsc cpuid extd_apicid tsc_known_freq pni pclmulqdq ssse3 fma cx16 sse4_1 sse4_2 movbe popcnt aes xsave avx f16c rdrand hypervisor lahf_lm cr8_legacy abm sse4a misalignsse 3dnowprefetch vmmcall fsgsbase bmi1 avx2 bmi2 invpcid rdseed adx clflushopt sha_ni arat
Hypervisor vendor:                       KVM
Virtualization type:                     full
L1d cache:                               32 KiB (1 instance)
L1i cache:                               32 KiB (1 instance)
L2 cache:                                1 MiB (1 instance)
L3 cache:                                16 MiB (1 instance)
NUMA node(s):                            1
NUMA node0 CPU(s):                       0
Vulnerability Gather data sampling:      Not affected
Vulnerability Indirect target selection: Not affected
Vulnerability Itlb multihit:             Not affected
Vulnerability L1tf:                      Not affected
Vulnerability Mds:                       Not affected
Vulnerability Meltdown:                  Not affected
Vulnerability Mmio stale data:           Not affected
Vulnerability Reg file data sampling:    Not affected
Vulnerability Retbleed:                  Not affected
Vulnerability Spec rstack overflow:      Vulnerable: Safe RET, no microcode
Vulnerability Spec store bypass:         Not affected
Vulnerability Spectre v1:                Mitigation; usercopy/swapgs barriers and __user pointer sanitization
Vulnerability Spectre v2:                Mitigation; Retpolines; STIBP disabled; RSB filling; PBRSB-eIBRS Not affected; BHI Not affected
Vulnerability Srbds:                     Not affected
Vulnerability Tsa:                       Vulnerable: Clear CPU buffers attempted, no microcode
Vulnerability Tsx async abort:           Not affected
Vulnerability Vmscape:                   Not affected

## Информация об оперативной памяти

MemTotal:        2021296 kB

## Информация о материнской плате

# dmidecode 3.6
Getting SMBIOS data from sysfs.
SMBIOS 2.5 present.

Handle 0x0008, DMI type 2, 15 bytes
Base Board Information
	Manufacturer: Oracle Corporation
	Product Name: VirtualBox
	Version: 1.2
	Serial Number: 0
	Asset Tag: Not Specified
	Features:
		Board is a hosting board
	Location In Chassis: Not Specified
	Chassis Handle: 0x0003
	Type: Motherboard
	Contained Object Handles: 0


## Информация о BIOS

# dmidecode 3.6
Getting SMBIOS data from sysfs.
SMBIOS 2.5 present.

Handle 0x0000, DMI type 0, 24 bytes
BIOS Information
	Vendor: innotek GmbH
	Version: VirtualBox
	Release Date: 12/01/2006
	Address: 0xE0000
	Runtime Size: 128 kB
	ROM Size: 128 kB
	Characteristics:
		ISA is supported
		PCI is supported
		Boot from CD is supported
		Selectable boot is supported
		8042 keyboard services are supported (int 9h)
		CGA/mono video services are supported (int 10h)
		ACPI is supported
		Targeted content distribution is supported
	BIOS Revision: 0.1
	Firmware Revision: 0.1


## Информация об устройствах PCI

00:00.0 Host bridge [0600]: Intel Corporation 440FX - 82441FX PMC [Natoma] [8086:1237] (rev 02)
00:01.0 ISA bridge [0601]: Intel Corporation 82371SB PIIX3 ISA [Natoma/Triton II] [8086:7000]
00:01.1 IDE interface [0101]: Intel Corporation 82371AB/EB/MB PIIX4 IDE [8086:7111] (rev 01)
00:02.0 VGA compatible controller [0300]: VMware SVGA II Adapter [15ad:0405]
00:03.0 Ethernet controller [0200]: Intel Corporation 82540EM Gigabit Ethernet Controller [8086:100e] (rev 02)
00:04.0 System peripheral [0880]: InnoTek Systemberatung GmbH VirtualBox Guest Service [80ee:cafe]
00:05.0 Multimedia audio controller [0401]: Intel Corporation 82801AA AC'97 Audio Controller [8086:2415] (rev 01)
00:06.0 USB controller [0c03]: Apple Inc. KeyLargo/Intrepid USB [106b:003f]
00:07.0 Bridge [0680]: Intel Corporation 82371AB/EB/MB PIIX4 ACPI [8086:7113] (rev 08)
00:0b.0 USB controller [0c03]: Intel Corporation 82801FB/FBM/FR/FW/FRW (ICH6 Family) USB2 EHCI Controller [8086:265c]
00:0d.0 SATA controller [0106]: Intel Corporation 82801HM/HEM (ICH8M/ICH8M-E) SATA Controller [AHCI mode] [8086:2829] (rev 02)

## Пользователи

Пользователь: root
UID: 0
Группы: root
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: nobody
UID: 65534
Группы: nogroup
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: myuser
UID: 1000
Группы: myuser cdrom floppy audio dip video plugdev users netdev bluetooth
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: rr
UID: 1001
Группы: rr sudo users
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: aam-1
UID: 1002
Группы: aam-1 users
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: u1
UID: 1003
Группы: u1 users project
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: u2
UID: 1004
Группы: u2 users project
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: u3
UID: 1005
Группы: u3 users project
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: u4
UID: 1006
Группы: u4 users sec2read
Последний вход: нет данных
Последняя смена пароля: нет данных

Пользователь: u5
UID: 1007
Группы: u5 users sec2read
Последний вход: нет данных
Последняя смена пароля: нет данных


## Параметры sshd

Эффективные параметры sshd:
port 22
logingracetime 120
maxauthtries 6
permitrootlogin no
pubkeyauthentication yes
passwordauthentication no

Строки конфигурации, явно содержащие эти параметры:
/etc/ssh/sshd_config:1:PermitRootLogin no
/etc/ssh/sshd_config:2:PasswordAuthentication no
/etc/ssh/sshd_config:6:PubkeyAuthentication yes
/etc/ssh/sshd_config.d/00-pr3-lab.conf:1:PermitRootLogin yes
/etc/ssh/sshd_config.d/00-pr3-lab.conf:2:MaxAuthTries 2
/etc/ssh/sshd_config.d/00-pr3-lab.conf:3:LoginGraceTime 30

## Топ-5 процессов по памяти

    PID    PPID USER     %MEM CMD
  13894   12531 rr       10.7 /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/node --dns-result-order=ipv4first /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/out/bootstrap-fork --type=extensionHost --transformURIs --useHostProxy=false
  12531   12527 rr        8.3 /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/node /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/out/server-main.js --connection-token=remotessh --accept-server-license-terms --start-server --enable-remote-auto-shutdown --socket-path=/tmp/code-0acd7898-f2b9-408e-9581-bc71e641f702
  12570   12531 rr        8.1 /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/node /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/out/bootstrap-fork --type=agentHost --logsPath /home/rr/.vscode-server/data/logs/20261216T033534 --user-data-dir /home/rr/.vscode-server/data --telemetry-level all
  12620   12570 rr        5.1 /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/node_modules/@microsoft/copilot-sdk-linux-x64/prebuilds/linux-x64/copilot-runtime --headless --no-auto-update --log-level info --stdio --no-auto-login
  13988   13894 rr        4.4 /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/node /home/rr/.vscode-server/cli/servers/Stable-b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97/server/extensions/markdown-language-features/dist/serverWorkerMain --node-ipc --clientProcessId=13894

## Подозрительные учётные записи

Пользователи с пустым полем пароля в /etc/shadow:

Пользователи с UID 0, кроме root:

## Файлы с SUID

-rwsr-xr-x root root /usr/bin/gpasswd
-rwsr-xr-x root root /usr/bin/sudo
-rwsr-xr-x root root /usr/bin/passwd
-rwsr-xr-x root root /usr/bin/newgrp
-rwsr-xr-x root root /usr/bin/chfn
-rwsr-xr-x root root /usr/bin/mount
-rwsr-xr-x root root /usr/bin/chsh
-rwsr-xr-x root root /usr/bin/umount
-rwsr-xr-x root root /usr/bin/su
```

### Лог запусков [`report.log`](PASSPORT/log/report.log)

```text
2026-12-16 04:37:55 format=v3 report=PASSPORT/inventory.txt user=root mode=root
2026-12-16 04:38:20 format=v3 report=PASSPORT/inventory.txt user=root mode=root
```

# ОТВЕТЫ НА КОНТРОЛЬНЫЕ ВОПРОСЫ

### 1. Зачем при создании SSH-ключа задаётся парольная фраза и от какой угрозы она защищает?

Парольная фраза защищает закрытый SSH-ключ от использования посторонними людьми в случае его кражи или копирования. Без парольной фразы человек, получивший файл закрытого ключа, потенциально может подключаться к серверам, где этот ключ разрешён. Парольная фраза шифрует закрытый ключ и требует дополнительной аутентификации при его использовании.

### 2. Зачем при первом подключении по SSH клиент показывает отпечаток ключа сервера и просит подтвердить его? Что произойдёт, если отпечаток изменится?

Отпечаток позволяет проверить подлинность SSH-сервера. При первом подключении клиент показывает отпечаток публичного ключа сервера, чтобы пользователь мог убедиться, что подключается к нужной машине. После подтверждения ключ сохраняется в файле `known_hosts`.

Если при следующем подключении отпечаток изменится, SSH предупредит о несовпадении ключа. Это может произойти после переустановки сервера или смены его ключей, но также может указывать на попытку атаки посредника. Поэтому изменение отпечатка необходимо проверить, прежде чем продолжать подключение.

### 3. Если у двух пользователей одинаковые пароли, можно ли понять это по `/etc/shadow`? Почему?

Надёжно определить это по `/etc/shadow` нельзя. В файле хранятся не сами пароли, а их хеши с использованием соли. Даже если два пользователя установили одинаковые пароли, из-за разных солей результаты хеширования обычно будут отличаться. Это затрудняет сравнение паролей по содержимому файла.

### 4. Атрибуты r, w, x, SUID, SGID и sticky bit

| Атрибут | Сокращённое название | Значение для файла | Значение для каталога |
|---|---|---|---|
| `r` | Read | Разрешает чтение содержимого файла. | Разрешает просматривать список имён файлов и каталогов. |
| `w` | Write | Разрешает изменять содержимое файла. | Разрешает создавать, удалять и переименовывать записи внутри каталога при наличии `x`. |
| `x` | Execute | Разрешает запуск файла как программы или скрипта. | Разрешает проходить через каталог и обращаться к объектам внутри него по имени. |
| `suid` | Set User ID | При запуске программа получает эффективный UID владельца файла. | В Linux обычно не используется для каталогов. |
| `sgid` | Set Group ID | При запуске программа получает эффективный GID группы-владельца файла. | Новые файлы и каталоги наследуют группу родительского каталога. |
| `sticky bit` | Sticky | Для обычных файлов в современных Linux практически не используется. | Ограничивает удаление и переименование файлов: это могут делать владелец файла, владелец каталога и root. |

### 5. Почему для удаления файла нужны права на каталог, а не на файл? Какие изменения вносит установка sticky bit на каталог?

Удаление файла означает удаление записи с его именем из каталога. Поэтому для удаления необходимы права записи `w` и прохода `x` на каталог. Права самого файла определяют возможность читать или изменять его содержимое, но не определяют возможность удалить его запись из каталога.

Sticky bit ограничивает удаление и переименование чужих файлов в общем каталоге. Даже если пользователь имеет право записи в каталог, он не может удалить файл другого пользователя. Это разрешено владельцу файла, владельцу каталога и пользователю root.

### 6. Команда setfacl для выдачи конкретному пользователю всех прав на файл. Как решить задание 3 из Части 3 с помощью ACL?

Для выдачи конкретному пользователю всех прав на файл используется команда:

```bash
setfacl -m u:имя_пользователя:rwx имя_файла
```

ACL позволяет назначать права отдельным пользователям без изменения владельца файла и без добавления пользователей в общую группу.

Для каталога `/DATA/sec2` можно назначить следующие права: `u1` получает полный доступ, `u4` и `u5` — только чтение и проход, остальные пользователи не получают доступа.

```bash
setfacl -m u:u1:rwx,u:u4:r-x,u:u5:r-x,m::rwx,o::--- /DATA/sec2
```

Чтобы новые объекты наследовали необходимые права, задаётся ACL по умолчанию:

```bash
setfacl -d -m u:u1:rwx,u:u4:r-x,u:u5:r-x,m::rwx,o::--- /DATA/sec2
```

Для уже существующих файлов права назначаются отдельно:

```bash
setfacl -m u:u1:rw-,u:u4:r--,u:u5:r--,m::rw-,o::--- /DATA/sec2/example.txt
```

Проверить установленные ACL можно командой:

```bash
getfacl /DATA/sec2
```

### 7. Чем различаются su, su - и sudo? Почему в Debian для повседневной работы рекомендуют sudo, а не пароль root?

Команда `su` переключает пользователя, обычно на root, сохраняя часть текущего окружения. Команда `su -` выполняет полноценный вход под другим пользователем и загружает его окружение, включая домашний каталог и настройки оболочки.

`sudo` позволяет запускать отдельные команды с повышенными привилегиями, если это разрешено настройками sudoers. Для повседневной работы `sudo` удобнее и безопаснее, поскольку не требуется постоянно использовать пароль root. Также можно ограничивать список разрешённых команд и вести журнал использования привилегий. Это соответствует принципу наименьших привилегий.

### 8. Удалось ли обойти ограничение sudo из Части 5? Почему правила с подстановочными знаками в sudoers считаются опасными?

Обойти ограничение sudo не удалось. В ходе проверки пользователь `u1` успешно выполнил команду `sudo passwd u2` и изменил пароль другого обычного пользователя. При попытке выполнить `sudo passwd root` и `sudo ls /root` система отказала в доступе, поскольку эти команды не соответствуют разрешённому правилу sudoers.

Команда `sudo -l -U u1` подтвердила, что пользователю разрешено выполнять от имени root только `/usr/bin/passwd` с аргументами, соответствующими шаблону `^u[0-9]+$`.

Правила с подстановочными знаками в sudoers могут быть опасными, поскольку способны разрешить больше вариантов аргументов, чем предполагал администратор. Это может привести к выполнению нежелательных команд или обходу ограничений. Поэтому необходимо точно задавать разрешённые команды и аргументы, а также проверять конфигурацию sudoers.

### 9. Чем отличается SIGTERM от SIGKILL? Какой из них процесс может перехватить?

`SIGTERM` — сигнал с просьбой завершить работу. Процесс может обработать его, выполнить необходимые действия перед завершением и корректно закрыть файлы.

`SIGKILL` — сигнал принудительного завершения процесса. Его нельзя перехватить, заблокировать или проигнорировать. Поэтому сначала обычно используют `SIGTERM`, а `SIGKILL` применяют, если процесс не завершился самостоятельно.

### 10. Что происходит с процессом, запущенным через `&`, при закрытии SSH-сессии, и почему `nohup` меняет это поведение? Почему у процесса с `nohup` PPID после этого стал другим?

Символ `&` запускает команду в фоновом режиме, но не отсоединяет процесс от SSH-сессии. При закрытии соединения процесс может получить сигнал `SIGHUP` и завершиться.

Команда `nohup` изменяет это поведение: она игнорирует сигнал `SIGHUP` и позволяет процессу продолжить работу после закрытия терминала. После завершения родительской оболочки процесс переподчиняется системному процессу, обычно PID 1 или другому процессу-сборщику. Поэтому значение PPID изменяется.

### 11. Что такое зомби-процесс? Можно ли его убить командой kill -9 и почему?

Зомби-процесс — это уже завершившийся процесс, информация о котором ещё остаётся в таблице процессов, потому что родительский процесс не забрал его код завершения с помощью `wait()`.

Убить зомби командой `kill -9` нельзя, поскольку он уже завершил выполнение и не исполняет инструкции. Для удаления записи родительский процесс должен получить статус завершения. Если родитель завершится, зомби будет переподчинён системному процессу, который должен обработать его статус.

### 12. Чем отличается вывод sshd -T от строк, найденных в sshd_config через grep? Приведите пример параметра, у которого они различаются.

Команда `grep` показывает строки, найденные в файле конфигурации. Она не определяет итоговое значение параметра и может не учитывать подключаемые конфигурационные файлы, комментарии и правила обработки настроек.

Команда `sshd -T` анализирует конфигурацию SSH-сервера и выводит эффективные значения параметров, которые будут использоваться сервером.

Например, в основном файле `sshd_config` может отсутствовать активная строка `PermitRootLogin`. В этом случае `grep` не покажет её, но `sshd -T` всё равно выведет эффективное значение параметра, полученное из настроек по умолчанию или подключаемых файлов.

### 13. Какой риск возникает, если владельцем исполняемого файла будет root и на этот файл будет установлен SUID?

Если исполняемый файл принадлежит root и имеет установленный SUID, программа при запуске получает эффективные права root независимо от того, какой пользователь её запустил.

Это создаёт серьёзный риск безопасности: если в программе есть уязвимость или возможность выполнять произвольные команды, обычный пользователь может получить привилегии root. Поэтому SUID для root следует устанавливать только на необходимые и тщательно проверенные программы.

# ЗАКЛЮЧЕНИЕ

В ходе практической работы были изучены основные механизмы безопасности операционной системы Linux. Были рассмотрены создание пользователей и групп, управление правами доступа к файлам и каталогам, использование специальных атрибутов SUID, SGID и sticky bit, а также настройка ACL.

Была выполнена настройка SSH-сервера и проверена аутентификация с использованием пароля и ключей. Изучены различия между `su`, `su -` и `sudo`, а также принципы ограничения привилегий с помощью sudoers.

В практической части были рассмотрены процессы Linux, их PID и PPID, состояния и сигналы управления. Были проверены запуск фоновых процессов, поведение при закрытии SSH-сессии и использование `nohup`.

Дополнительно был доработан скрипт инвентаризации [`lab_02/script_passport.sh`](/lab_02/script_passport.sh) до версии V3 [`lab_03/script_passport.sh`](script_passport.sh). В него добавлены проверки пользователей, параметров SSH-сервера, процессов, подозрительных учётных записей и файлов с установленным SUID. Также реализованы функции проверки привилегий, формирования отчёта, логирования и удаления временных файлов.

В результате работы были получены практические навыки администрирования Debian Linux, настройки удалённого доступа, управления пользователями и процессами, а также проверки базовых параметров безопасности системы.