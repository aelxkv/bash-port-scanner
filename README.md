# Bash Port Scanner

A lightweight TCP port scanner written in Bash. It uses Bash's built-in `/dev/tcp`, so Nmap is not needed.

## Features
- Single ports, ranges and comma-separated lists
- Parallel scanning with adjustable timeout
- Common service name guesses
- Optional report file

## Requirements
Bash 4.3+ and `timeout` (coreutils). Works on Linux and Termux.

## Usage
```bash
chmod +x portscan.sh
./portscan.sh scanme.nmap.org
./portscan.sh -p 22,80,443 scanme.nmap.org
./portscan.sh -p 1-5000 -t 2 -j 200 -o report.txt 127.0.0.1
```

| Option | Meaning | Default |
|---|---|---|
| `-p` | Ports to scan | `1-1024` |
| `-t` | Timeout per port (seconds) | `1` |
| `-j` | Parallel checks | `100` |
| `-o` | Save report to file | off |

## Limitations
TCP only. Closed and filtered ports are not told apart. Service names are guesses based on port numbers.

## Disclaimer
Scan only systems you own or have explicit permission to test.
