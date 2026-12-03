# System Resource Monitoring Tool

**Course:** Operating Systems and Shell Programming (Mini Project)
**Institute:** Budge Budge Institute of Technology (BBIT)
**Section:** CSE-3D+IT, AY 2026-2027 | **Group:** 3

## Team Members
| Roll No. | Name |
|---|---|
| 27600125157 | Mijan Khan |
| 27600125158 | Sandip Naskar |
| 27600125159 | Samyak Shaw |
| 27600125160 | Sushmita Mondal |
| 27600125161 | Poushali Manna |

## Problem Statement
A college server becomes slow when several users access it simultaneously. The administrator needs to monitor CPU usage, memory consumption and disk availability. This tool uses Linux commands and shell scripting to display resource usage and alert the administrator when predefined limits are exceeded.

## Features
- Real-time CPU, memory and disk usage (percent)
- Configurable thresholds for each resource
- Colour status: OK (green), WARNING (yellow, above 75% of limit), ALERT (red)
- Alerts written to `logs/alerts.log`, every reading to `logs/sysmon.log`
- Shows top 5 CPU-consuming processes when an alert fires
- One-time or continuous monitoring; clean exit on Ctrl+C
- Input validation and help option

## Requirements
Linux (Ubuntu/Debian/WSL), Bash 4+, standard tools: `free`, `df`, `ps`, `awk`, `uptime`.

## Execution Instructions
```bash
git clone <your-repo-link>
cd system-resource-monitor
chmod +x sysmon.sh
./sysmon.sh                    # continuous, default limits (80%)
./sysmon.sh -n 1               # single check
./sysmon.sh -c 70 -m 75 -d 90  # custom thresholds
./sysmon.sh -i 10 -n 6         # every 10 s, 6 times
./sysmon.sh -h                 # help
```

## Options
| Option | Meaning | Default |
|---|---|---|
| -c | CPU threshold % | 80 |
| -m | Memory threshold % | 80 |
| -d | Disk threshold % | 80 |
| -i | Interval (seconds) | 5 |
| -n | Number of checks (0 = forever) | 0 |
| -h | Help | - |

## How It Works
- **CPU:** reads `/proc/stat` twice, 1 second apart; usage = (total delta - idle delta) / total delta x 100.
- **Memory:** `free` gives used/total; percentage computed with `awk`.
- **Disk:** `df /` and the Use% column of the root filesystem.
- **Alerting:** if value >= limit, a message is printed, a terminal bell rings and the event is logged.

## Testing the Alert
Use a very low limit to force an alert: `./sysmon.sh -n 1 -m 1`
To stress the CPU: `yes > /dev/null &` then run `./sysmon.sh -n 1 -c 50`, then `kill %1`.

## Sample Output
See `sample_output/sample_run.txt` and `sample_output/sample_alert.txt`.

## Project Structure
```
system-resource-monitor/
├── sysmon.sh
├── README.md
├── logs/
└── sample_output/
```

## Future Scope
Email/SMS alerts, per-process monitoring, cron scheduling, network usage, web dashboard.
