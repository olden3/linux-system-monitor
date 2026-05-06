#!/usr/bin/env bash
# ============================================================
# Linux System Monitor
# Single-file Bash script for a beginner-friendly Linux project
#
# Features:
#   - Shows system information
#   - Shows CPU uptime, load average, and estimated CPU usage
#   - Shows memory usage
#   - Shows disk usage
#   - Shows top running processes
#   - Provides optional warning messages
#   - Supports one-time report, refresh/watch mode, and log saving
#
# How to run:
#   chmod +x linux_system_monitor.sh
#   ./linux_system_monitor.sh
#
# Examples:
#   ./linux_system_monitor.sh
#   ./linux_system_monitor.sh --processes 15
#   ./linux_system_monitor.sh --log
#   ./linux_system_monitor.sh --watch 5
#   ./linux_system_monitor.sh --watch 5 --log system_report.log
# ============================================================

set -o pipefail

VERSION="1.0"
PROCESS_COUNT=10
REFRESH_SECONDS=0
LOG_FILE=""
USE_COLOR=1

CPU_WARN=80
MEM_WARN=80
DISK_WARN=80

# Help menu
show_help() {
    cat <<EOF
Linux System Monitor v$VERSION

Usage:
  ./linux_system_monitor.sh [options]

Options:
  -h, --help                 Show this help message
  -v, --version              Show script version
  -p, --processes NUMBER     Number of running processes to show
  -w, --watch SECONDS        Refresh the report every SECONDS
  -l, --log [FILE]           Save report output to a log file
                              Default file: system_monitor.log
      --no-color             Disable colored output
      --cpu-warn NUMBER      CPU warning threshold percentage
      --mem-warn NUMBER      Memory warning threshold percentage
      --disk-warn NUMBER     Disk warning threshold percentage

Examples:
  ./linux_system_monitor.sh
  ./linux_system_monitor.sh --processes 15
  ./linux_system_monitor.sh --watch 5
  ./linux_system_monitor.sh --log
  ./linux_system_monitor.sh --watch 10 --log my_report.log

EOF
}

# Basic validation helpers
is_positive_number() {
    [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

is_percentage() {
    [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 0 ] && [ "$1" -le 100 ]
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Parse command-line options
while [ "$#" -gt 0 ]; do
    case "$1" in
        -h|--help)
            show_help
            exit 0
            ;;
        -v|--version)
            echo "Linux System Monitor v$VERSION"
            exit 0
            ;;
        -p|--processes)
            shift
            if [ -z "${1:-}" ] || ! is_positive_number "$1"; then
                echo "Error: --processes requires a positive number."
                exit 1
            fi
            PROCESS_COUNT="$1"
            ;;
        -w|--watch)
            shift
            if [ -z "${1:-}" ] || ! is_positive_number "$1"; then
                echo "Error: --watch requires a positive number of seconds."
                exit 1
            fi
            REFRESH_SECONDS="$1"
            ;;
        -l|--log)
            if [ -n "${2:-}" ] && [[ "$2" != -* ]]; then
                LOG_FILE="$2"
                shift
            else
                LOG_FILE="system_monitor.log"
            fi
            ;;
        --no-color)
            USE_COLOR=0
            ;;
        --cpu-warn)
            shift
            if [ -z "${1:-}" ] || ! is_percentage "$1"; then
                echo "Error: --cpu-warn requires a number from 0 to 100."
                exit 1
            fi
            CPU_WARN="$1"
            ;;
        --mem-warn)
            shift
            if [ -z "${1:-}" ] || ! is_percentage "$1"; then
                echo "Error: --mem-warn requires a number from 0 to 100."
                exit 1
            fi
            MEM_WARN="$1"
            ;;
        --disk-warn)
            shift
            if [ -z "${1:-}" ] || ! is_percentage "$1"; then
                echo "Error: --disk-warn requires a number from 0 to 100."
                exit 1
            fi
            DISK_WARN="$1"
            ;;
        *)
            echo "Error: Unknown option: $1"
            echo "Use --help to see available options."
            exit 1
            ;;
    esac
    shift
done

# Color setup
if [ "$USE_COLOR" -eq 1 ] && command_exists tput && [ -t 1 ]; then
    BOLD="$(tput bold)"
    RESET="$(tput sgr0)"
    BLUE="$(tput setaf 4)"
    GREEN="$(tput setaf 2)"
    YELLOW="$(tput setaf 3)"
    RED="$(tput setaf 1)"
else
    BOLD=""
    RESET=""
    BLUE=""
    GREEN=""
    YELLOW=""
    RED=""
fi

# Formatting helpers
line() {
    printf '%*s\n' 70 '' | tr ' ' '='
}

small_line() {
    printf '%*s\n' 70 '' | tr ' ' '-'
}

section_title() {
    echo
    echo "${BLUE}${BOLD}$1${RESET}"
    small_line
}

warning_line() {
    echo "${YELLOW}WARNING:${RESET} $1"
}

ok_line() {
    echo "${GREEN}OK:${RESET} $1"
}

# CPU usage calculation
# Uses /proc/stat and compares two readings.
get_cpu_usage_percent() {
    # First method: calculate CPU usage from /proc/stat.
    # This is a common Linux method because it compares idle time to total time.
    if [ -r /proc/stat ]; then
        read -r _ user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1 _ < /proc/stat
        idle_total1=$((idle1 + iowait1))
        total1=$((user1 + nice1 + system1 + idle1 + iowait1 + irq1 + softirq1 + steal1))

        sleep 1

        read -r _ user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 _ < /proc/stat
        idle_total2=$((idle2 + iowait2))
        total2=$((user2 + nice2 + system2 + idle2 + iowait2 + irq2 + softirq2 + steal2))

        idle_delta=$((idle_total2 - idle_total1))
        total_delta=$((total2 - total1))

        if [ "$total_delta" -gt 0 ]; then
            awk -v idle="$idle_delta" -v total="$total_delta" \
                'BEGIN { printf "%.1f", 100 * (total - idle) / total }'
            return
        fi
    fi

    # Fallback method: use top if /proc/stat is unavailable or not changing.
    if command_exists top; then
        top -bn1 2>/dev/null | awk '
            /Cpu\(s\)|%Cpu/ {
                for (i = 1; i <= NF; i++) {
                    if ($i ~ /^id,?$/) {
                        idle = $(i - 1)
                        gsub(",", "", idle)
                        if (idle ~ /^[0-9.]+$/) {
                            printf "%.1f", 100 - idle
                            exit
                        }
                    }
                }
            }'
        return
    fi

    echo "N/A"
}

# Memory usage calculation
get_memory_usage_percent() {
    if ! command_exists free; then
        echo "N/A"
        return
    fi

    free -m | awk '/^Mem:/ {
        if ($2 > 0) {
            printf "%.0f", ($3 / $2) * 100
        } else {
            print "N/A"
        }
    }'
}

# Root disk usage calculation
get_root_disk_usage_percent() {
    if ! command_exists df; then
        echo "N/A"
        return
    fi

    df -P / 2>/dev/null | awk 'NR==2 {
        gsub("%", "", $5)
        print $5
    }'
}

# Status check helper
check_threshold() {
    local label="$1"
    local value="$2"
    local threshold="$3"

    if [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        awk -v value="$value" -v threshold="$threshold" -v label="$label" '
            BEGIN {
                if (value >= threshold) {
                    printf "WARNING: %s is high at %.1f%%. Threshold is %d%%.\n", label, value, threshold
                } else {
                    printf "OK: %s is %.1f%%. Threshold is %d%%.\n", label, value, threshold
                }
            }'
    else
        echo "INFO: $label percentage could not be calculated on this system."
    fi
}

# System information section
show_system_info() {
    section_title "SYSTEM INFORMATION"

    echo "Report Time : $(date '+%Y-%m-%d %H:%M:%S')"

    if command_exists hostname; then
        echo "Hostname    : $(hostname)"
    else
        echo "Hostname    : Not available"
    fi

    if command_exists whoami; then
        echo "Current User: $(whoami)"
    else
        echo "Current User: Not available"
    fi

    if command_exists uname; then
        echo "Kernel      : $(uname -r)"
        echo "Operating   : $(uname -o 2>/dev/null || uname -s)"
        echo "Machine     : $(uname -m)"
    else
        echo "Kernel      : Not available"
        echo "Operating   : Not available"
        echo "Machine     : Not available"
    fi
}

# CPU information section
show_cpu_info() {
    section_title "CPU INFORMATION"

    if command_exists uptime; then
        echo "Uptime and Load Average:"
        uptime
    else
        echo "uptime command not available."
    fi

    echo

    if [ -r /proc/cpuinfo ]; then
        cpu_model="$(awk -F': ' '/model name/ {print $2; exit}' /proc/cpuinfo)"
        cpu_cores="$(grep -c '^processor' /proc/cpuinfo 2>/dev/null)"
        [ -n "$cpu_model" ] && echo "CPU Model   : $cpu_model"
        [ -n "$cpu_cores" ] && echo "CPU Cores   : $cpu_cores"
    else
        echo "CPU details : /proc/cpuinfo not available."
    fi

    cpu_usage="$(get_cpu_usage_percent)"
    if [[ "$cpu_usage" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "CPU Usage   : ${cpu_usage}%"
    else
        echo "CPU Usage   : $cpu_usage"
    fi
}

# Memory usage section
show_memory_info() {
    section_title "MEMORY USAGE"

    if command_exists free; then
        free -h
    else
        echo "free command not available."
    fi

    mem_usage="$(get_memory_usage_percent)"
    echo
    if [[ "$mem_usage" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "Memory Used : ${mem_usage}%"
    else
        echo "Memory Used : $mem_usage"
    fi
}

# Disk usage section
show_disk_info() {
    section_title "DISK USAGE"

    if command_exists df; then
        echo "Mounted filesystems:"
        df -h --total 2>/dev/null || df -h
    else
        echo "df command not available."
    fi

    disk_usage="$(get_root_disk_usage_percent)"
    echo
    if [[ "$disk_usage" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "Root Disk Used (/): ${disk_usage}%"
    else
        echo "Root Disk Used (/): $disk_usage"
    fi
}

# Running processes section
show_process_info() {
    section_title "RUNNING PROCESSES"

    if command_exists ps; then
        echo "Top $PROCESS_COUNT processes by CPU usage:"
        ps -eo pid,user,comm,%cpu,%mem --sort=-%cpu 2>/dev/null | head -n $((PROCESS_COUNT + 1))

        echo
        echo "Top $PROCESS_COUNT processes by memory usage:"
        ps -eo pid,user,comm,%cpu,%mem --sort=-%mem 2>/dev/null | head -n $((PROCESS_COUNT + 1))
    else
        echo "ps command not available."
    fi
}

# Warning summary section
show_warning_summary() {
    section_title "STATUS WARNINGS"

    cpu_usage="${cpu_usage:-$(get_cpu_usage_percent)}"
    mem_usage="${mem_usage:-$(get_memory_usage_percent)}"
    disk_usage="${disk_usage:-$(get_root_disk_usage_percent)}"

    cpu_status="$(check_threshold "CPU usage" "$cpu_usage" "$CPU_WARN")"
    mem_status="$(check_threshold "Memory usage" "$mem_usage" "$MEM_WARN")"
    disk_status="$(check_threshold "Root disk usage" "$disk_usage" "$DISK_WARN")"

    for status in "$cpu_status" "$mem_status" "$disk_status"; do
        case "$status" in
            WARNING:*) warning_line "${status#WARNING: }" ;;
            OK:*) ok_line "${status#OK: }" ;;
            *) echo "$status" ;;
        esac
    done
}

# Main report
generate_report() {
    clear 2>/dev/null || true

    line
    echo "${BOLD}LINUX SYSTEM MONITOR${RESET}"
    line

    # Reset calculated values each time the report refreshes.
    cpu_usage=""
    mem_usage=""
    disk_usage=""

    show_system_info
    show_cpu_info
    show_memory_info
    show_disk_info
    show_process_info
    show_warning_summary

    echo
    line
    echo "End of report"
    line
}

# Save report to log
# Uses a temporary file to capture the same report output.
save_report_to_log() {
    local temp_file
    temp_file="$(mktemp)"

    # Disable color in log output for readability.
    old_use_color="$USE_COLOR"
    USE_COLOR=0
    BOLD=""
    RESET=""
    BLUE=""
    GREEN=""
    YELLOW=""
    RED=""

    generate_report > "$temp_file"

    {
        cat "$temp_file"
        echo
        echo
    } >> "$LOG_FILE"

    rm -f "$temp_file"

    USE_COLOR="$old_use_color"
}

# Program start
if [ -n "$LOG_FILE" ]; then
    touch "$LOG_FILE" 2>/dev/null
    if [ "$?" -ne 0 ]; then
        echo "Error: Cannot write to log file: $LOG_FILE"
        exit 1
    fi
fi

if [ "$REFRESH_SECONDS" -gt 0 ]; then
    while true; do
        generate_report

        if [ -n "$LOG_FILE" ]; then
            save_report_to_log
            echo
            echo "Report also saved to: $LOG_FILE"
        fi

        echo
        echo "Refreshing every $REFRESH_SECONDS seconds. Press Ctrl+C to stop."
        sleep "$REFRESH_SECONDS"
    done
else
    generate_report

    if [ -n "$LOG_FILE" ]; then
        save_report_to_log
        echo
        echo "Report also saved to: $LOG_FILE"
    fi
fi
