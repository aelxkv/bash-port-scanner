#!/usr/bin/env bash
# portscan.sh - TCP connect port scanner using Bash's /dev/tcp
# Scan only systems you own or have permission to test.

PORTS="1-1024"
TIMEOUT=1
JOBS=100
OUTFILE=""

usage() {
    cat <<USAGE
Usage: $0 [options] <host>
  -p PORTS   Ports: 80 | 20-100 | 22,80,443 (default: $PORTS)
  -t SECS    Timeout per port (default: $TIMEOUT)
  -j JOBS    Parallel checks (default: $JOBS)
  -o FILE    Save results to FILE
  -h         Show this help
USAGE
}

die() { echo "Error: $*" >&2; exit 1; }

while getopts ":p:t:j:o:h" opt; do
    case $opt in
        p) PORTS=$OPTARG ;;
        t) TIMEOUT=$OPTARG ;;
        j) JOBS=$OPTARG ;;
        o) OUTFILE=$OPTARG ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

[[ $# -eq 1 ]] || { usage >&2; exit 1; }
HOST=$1
[[ $TIMEOUT =~ ^[1-9][0-9]*$ ]] || die "timeout must be a positive integer"
[[ $JOBS =~ ^[1-9][0-9]*$ ]] || die "jobs must be a positive integer"
command -v timeout >/dev/null || die "'timeout' command not found"

# Expand "22,80,8000-8010" into a list of ports
port_list=()
IFS=',' read -ra parts <<< "$PORTS"
for part in "${parts[@]}"; do
    [[ $part =~ ^([0-9]{1,5})(-([0-9]{1,5}))?$ ]] || die "invalid port: $part"
    start=$((10#${BASH_REMATCH[1]}))
    end=$((10#${BASH_REMATCH[3]:-$start}))
    (( start >= 1 && end <= 65535 && start <= end )) || die "invalid range: $part"
    for ((p = start; p <= end; p++)); do port_list+=("$p"); done
done

# Stop early if the hostname does not resolve
probe=$(LC_ALL=C timeout 3 bash -c 'exec 3<>"/dev/tcp/$1/1"' _ "$HOST" 2>&1)
[[ $probe =~ (Name\ or\ service|No\ address|name\ resolution) ]] && die "cannot resolve $HOST"

results=$(mktemp) || die "cannot create temp file"
trap 'rm -f "$results"' EXIT
trap 'exit 130' INT TERM

scan_port() {
    if timeout "$TIMEOUT" bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$HOST" "$1" 2>/dev/null; then
        echo "$1" >> "$results"
    fi
}

service_name() {
    case $1 in
        21) echo FTP ;;      22) echo SSH ;;       23) echo Telnet ;;
        25) echo SMTP ;;     53) echo DNS ;;       80) echo HTTP ;;
        110) echo POP3 ;;    143) echo IMAP ;;     443) echo HTTPS ;;
        445) echo SMB ;;     3306) echo MySQL ;;   3389) echo RDP ;;
        5432) echo PostgreSQL ;; 8080) echo HTTP-Alt ;;
        *) echo unknown ;;
    esac
}

report() {
    echo "Scan report for $HOST ($(date '+%Y-%m-%d %H:%M:%S'))"
    echo "Ports scanned: ${#port_list[@]}"
    echo
    if [[ -s $results ]]; then
        printf '%-8s %-6s %s\n' PORT STATE "SERVICE (guess)"
        sort -n "$results" | while read -r port; do
            printf '%-8s %-6s %s\n' "$port/tcp" open "$(service_name "$port")"
        done
    else
        echo "No open ports found."
    fi
    echo
    echo "Finished in ${SECONDS}s"
}

SECONDS=0
running=0
for port in "${port_list[@]}"; do
    scan_port "$port" &
    if (( ++running >= JOBS )); then
        wait -n
        ((running--))
    fi
done
wait

if [[ -n $OUTFILE ]]; then
    report | tee "$OUTFILE"
else
    report
fi
