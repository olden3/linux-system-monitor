# Linux System Monitor Script

## Overview

`linux_system_monitor.sh` is a Bash script that displays important Linux system information in one organized terminal report. The script helps users quickly check system status without manually typing multiple Linux commands.

The script is designed for beginner Linux users and focuses on clear output, simple commands, and useful system monitoring information.

## What the Script Displays

The script displays the following information:

### 1. System Information

This section shows basic details about the computer, including:

- Report date and time
- Hostname
- Current user
- Kernel version
- Operating system type
- Machine architecture

### 2. CPU Information

This section shows CPU-related information, including:

- System uptime
- Load average
- CPU model
- Number of CPU cores
- Estimated CPU usage percentage

### 3. Memory Usage

This section shows memory information using a human-readable format, including:

- Total memory
- Used memory
- Free memory
- Available memory
- Swap usage
- Memory usage percentage

### 4. Disk Usage

This section shows disk space information, including:

- Filesystem name
- Total disk size
- Used disk space
- Available disk space
- Disk usage percentage
- Mount point

### 5. Running Processes

This section shows active processes on the system, including:

- Top processes by CPU usage
- Top processes by memory usage
- Process ID
- User running the process
- Command name
- CPU percentage
- Memory percentage

### 6. Status Warnings

The script checks CPU, memory, and disk usage against warning thresholds. If usage is high, the script displays a warning message.

Default warning thresholds:

- CPU usage: 80%
- Memory usage: 80%
- Disk usage: 80%

## Script Features

- Runs from the Linux terminal
- Uses Bash scripting
- Combines multiple Linux commands into one report
- Displays CPU, memory, disk, and process information
- Uses clear headings and separators
- Includes comments inside the script
- Supports optional log saving
- Supports refresh/watch mode
- Allows the number of displayed processes to be changed
- Allows warning thresholds to be changed
- Can run with or without colored output

## Commands Used by the Script

The script uses common Linux commands such as:

```bash
date
hostname
whoami
uname
uptime
free
df
ps
top
```

Most Linux systems already include these commands.

## How to Run the Script

First, give the script executable permission:

```bash
chmod +x linux_system_monitor.sh
```

Then run the script:

```bash
./linux_system_monitor.sh
```

## Script Options

| Option | Description |
|---|---|
| `-h`, `--help` | Shows the help menu |
| `-v`, `--version` | Shows the script version |
| `-p`, `--processes NUMBER` | Chooses how many processes to display |
| `-w`, `--watch SECONDS` | Refreshes the report every selected number of seconds |
| `-l`, `--log [FILE]` | Saves the report output to a log file |
| `--no-color` | Disables colored terminal output |
| `--cpu-warn NUMBER` | Changes the CPU warning percentage |
| `--mem-warn NUMBER` | Changes the memory warning percentage |
| `--disk-warn NUMBER` | Changes the disk warning percentage |

## Example Usage

Run the script one time:

```bash
./linux_system_monitor.sh
```

Show 15 processes:

```bash
./linux_system_monitor.sh --processes 15
```

Save the output to the default log file:

```bash
./linux_system_monitor.sh --log
```

Save the output to a custom log file:

```bash
./linux_system_monitor.sh --log system_report.log
```

Refresh the report every 5 seconds:

```bash
./linux_system_monitor.sh --watch 5
```

Refresh every 5 seconds and save to a log file:

```bash
./linux_system_monitor.sh --watch 5 --log system_report.log
```

Disable colored output:

```bash
./linux_system_monitor.sh --no-color
```

Change the warning thresholds:

```bash
./linux_system_monitor.sh --cpu-warn 70 --mem-warn 75 --disk-warn 85
```

Show the help menu:

```bash
./linux_system_monitor.sh --help
```

## Sample Output Structure

When the script runs, the output is organized like this:

```text
======================================================================
LINUX SYSTEM MONITOR
======================================================================

SYSTEM INFORMATION
----------------------------------------------------------------------

CPU INFORMATION
----------------------------------------------------------------------

MEMORY USAGE
----------------------------------------------------------------------

DISK USAGE
----------------------------------------------------------------------

RUNNING PROCESSES
----------------------------------------------------------------------

STATUS WARNINGS
----------------------------------------------------------------------

======================================================================
End of report
======================================================================
```

## Notes

- The script should be run on a Linux or Unix-like system.
- Some information may vary depending on the operating system and available commands.
- The script is written as a single Bash file.
- No extra installation is required on most Linux systems.
