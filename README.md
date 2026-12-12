# SysPet – Your computer has feelings

A system-monitoring pet built for the Operating Systems Project. It uses Bash/Linux metrics, CSV history, HTML/CSS/JavaScript, prediction, security checks and Docker Compose.

## Requirements
- Linux (Ubuntu recommended), or Windows 11 with WSL2 + Ubuntu
- Docker Engine and Docker Compose plugin (or Docker Desktop with WSL integration)
- Git
- A browser

> The project is designed to run on Linux. On Windows, run Docker Compose from an Ubuntu/WSL2 terminal. Host metric visibility depends on Docker/WSL configuration. Temperature may be unavailable in virtual machines.

## Run
From the project root:

```bash
docker compose up --build -d
docker compose ps
```

Open http://localhost:8080

View logs:
```bash
docker compose logs -f collector
docker compose logs -f brain
docker compose logs -f guard
```

Stop:
```bash
docker compose down
```

Remove stored history too (this permanently deletes the named Docker volume):
```bash
docker compose down -v
```

## Services
- `collector`: Bash collector; writes `/data/history.csv`, `/data/current.json`, and `/data/alerts.json`.
- `brain`: analyzes recent history and writes `/data/prediction.json`.
- `guard`: checks authentication logs, listening ports and configured file hashes.
- `web`: Nginx serves the dashboard and shared data files.

The collector reads host `/proc`, `/sys`, and filesystem information through read-only mounts. Some host metrics can be restricted by the OS or Docker environment. The guard's available authentication logs vary by Linux distribution; it checks common `auth.log` and `secure` paths.

## Data format
`history.csv` has a header and one measurement per collector interval. It includes epoch time, readable time, CPU percentage, memory percentage, disk free percentage, network receive/transmit bytes, and temperature in Celsius (or `null`).

`sample_data/demo_history.csv` is **synthetic demonstration data**, not measurements from a real computer. The live collector creates its own data after startup.

## Mood rules
Thresholds are configurable in `docker-compose.yml`:
- Tired: CPU >= `CPU_TIRED`
- Hungry: free disk percentage <= `DISK_HUNGRY`
- Feverish: temperature >= `TEMP_FEVER`
- Scared: a guard security event is active
- Worried: brain predicts a high CPU trend
- Sleeping: low CPU activity for several consecutive samples
- Happy: none of the above

The dashboard applies this priority: Scared, Feverish, Hungry, Tired, Worried, Sleeping, Happy. Adjust thresholds using your own stress diary and document your choices in `DESIGN.md`.

## Project structure
```text
SysPet/
├── collector/
├── brain/
├── guard/
├── web/
├── sample_data/
├── evidence/
├── DESIGN.md
├── AI_LOG.md
└── docker-compose.yml
```

## Important university requirements still belonging to your team
1. Register a unique creature name and sketch with your TA.
2. Each team member draws at least one mood face; document authorship.
3. Each member runs the required CPU, disk and memory experiments on their own machine and captures genuine screenshots/history lines.
4. Record three real team bug stories and design decisions.
5. Use one Git branch per part, pull requests reviewed by another member, and at least 15 meaningful commits across at least 3 weeks.
6. Every member must understand all four parts and be able to explain code.
7. Keep `AI_LOG.md` accurate. Do not claim that synthetic demo data or another person's experiment is your own.

## Suggested stress experiments (run only on your own test machine)
CPU (creates a busy process; stop it afterwards):
```bash
yes > /dev/null &
CPU_PID=$!
sleep 120
kill "$CPU_PID"
```

Disk (creates a 1 GiB temporary file; ensure sufficient free space):
```bash
fallocate -l 1G big.tmp
df -h .
rm big.tmp
```

Memory: open several tabs/programs gradually while observing the dashboard. Do not intentionally exhaust RAM.

Capture your own username and hostname in evidence screenshots:
```bash
whoami
hostname
date
```

## Troubleshooting
- Port 8080 already in use: change the left side of `"8080:80"` in `docker-compose.yml`.
- No temperature: normal on some laptops/VMs. Use an extra metric as allowed by the assignment and explain it in `DESIGN.md`.
- No auth log: check your distribution's journal/authentication logging configuration; do not assume an empty file means there were no failed logins.
- Blank dashboard: wait 10–20 seconds for first samples, then inspect `docker compose logs`.
- WSL metrics: Docker may report WSL VM metrics rather than all Windows host metrics. State this limitation in your report.

## Team ownership
Fill in the actual names and branches in `README.md` before submission:
- Senses / collector:
- Face / web:
- Brain:
- Guard dog:
- Creature design and mood-face artists:
