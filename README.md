# SysPet – Your Computer Has Feelings

SysPet is a system-monitoring pet developed for the Operating Systems Project. It monitors computer health using Bash/Linux metrics and represents the system's condition through a virtual pet with different moods.

The project uses CSV history, HTML, CSS, JavaScript, prediction, security checks, and Docker Compose.

## Requirements

- Linux (Ubuntu recommended), or Windows 11 with WSL2 and Ubuntu.
- Docker Engine and Docker Compose plugin (or Docker Desktop with WSL integration).
- Git.
- A web browser.

> The project is designed to run on Linux. On Windows, run Docker Compose from an Ubuntu/WSL2 terminal. Host metric visibility depends on Docker/WSL configuration. Temperature may be unavailable in virtual machines.

## How to Run

Open a terminal in the project root folder and run:

```bash
docker compose up --build -d
docker compose ps
```

Open the dashboard in your browser:

http://localhost:8080

### View Service Logs

```bash
docker compose logs -f collector
docker compose logs -f brain
docker compose logs -f guard
```

### Stop the Project

```bash
docker compose down
```

To remove stored history as well (this permanently deletes the named Docker volume):

```bash
docker compose down -v
```

## Project Components

- `collector`: Collects system information using Bash scripts. It writes `/data/history.csv`, `/data/current.json`, `/data/alerts.json`, and `/data/alerts.log`.
- `brain`: Analyzes recent system history and generates predictions about the computer's condition.
- `guard`: Performs security checks, including authentication logs, listening ports, and configured file hashes.
- `web`: Uses HTML, CSS, JavaScript, and Nginx to display the dashboard, system information, pet moods, and alerts.

The collector reads host `/proc`, `/sys`, and filesystem information through read-only mounts. Some host metrics can be restricted by the operating system or Docker environment.

The Guard-Dog's available authentication logs depend on the Linux distribution. It checks common `auth.log` and `secure` paths.

## Data Format

The `history.csv` file contains a header and one measurement per collector interval.

It includes:

- Epoch time.
- Readable date and time.
- CPU usage percentage.
- Memory usage percentage.
- Disk free percentage.
- Network received and transmitted bytes.
- Temperature in Celsius, or `null` when unavailable.

The `sample_data/demo_history.csv` file contains synthetic demonstration data. It does not represent measurements from a real computer.

The live collector generates its own data after the project starts.

## Pet Mood Rules

SysPet has seven moods:

- Happy: None of the warning conditions are active.
- Tired: CPU usage reaches or exceeds the `CPU_TIRED` threshold.
- Hungry: Free disk percentage reaches or falls below the `DISK_HUNGRY` threshold.
- Feverish: Temperature reaches or exceeds the `TEMP_FEVER` threshold.
- Scared: A Guard-Dog security event is active.
- Worried: The Brain predicts a high CPU condition.
- Sleeping: CPU activity remains low for several consecutive samples.

Thresholds can be configured in `docker-compose.yml`.

The dashboard applies the following mood priority:

1. Scared
2. Feverish
3. Hungry
4. Tired
5. Worried
6. Sleeping
7. Happy

Thresholds should be adjusted based on the team's stress experiments and documented in `DESIGN.md`.

## Project Structure

```text
SysPet/
├── collector/
│   ├── Dockerfile
│   └── collect.sh
├── brain/
│   ├── Dockerfile
│   └── predict.sh
├── guard/
│   ├── Dockerfile
│   └── guard.sh
├── web/
│   ├── Dockerfile
│   ├── app.js
│   ├── index.html
│   ├── report.html
│   └── styles.css
├── data/
├── sample_data/
├── evidence/
│   ├── README.md
│   ├── bug-stories.md
│   └── decisions.md
├── DESIGN.md
├── AI_LOG.md
├── docker-compose.yml
├── .gitignore
└── README.md
```

The `data/` folder stores generated system measurements, alerts, and prediction files.

## University Project Requirements

The following requirements are part of the team's submission:

1. Register a unique creature name and sketch with the TA.
2. Each team member draws at least one mood face and documents their authorship.
3. Each team member performs the required CPU, disk, and memory experiments on their own machine and captures genuine screenshots and matching history lines.
4. Record three real team bug stories and document the design decisions.
5. Use one Git branch per project part, with pull requests reviewed by another team member, and aim for at least 15 meaningful commits across at least three weeks.
6. Every team member should understand all four project components and be able to explain the code.
7. Keep `AI_LOG.md` accurate and document how AI assistance was used.

## Suggested Stress Experiments

Run these experiments only on your own test machine.

### CPU Experiment

This command creates a busy process for two minutes. It should be stopped afterwards.

```bash
yes > /dev/null &
CPU_PID=$!
sleep 120
kill "$CPU_PID"
```

### Disk Experiment

This command creates a temporary 1 GiB file. Make sure sufficient free disk space is available.

```bash
fallocate -l 1G big.tmp
df -h .
rm big.tmp
```

### Memory Experiment

Open several browser tabs or programs gradually while observing the dashboard. Do not intentionally exhaust the available RAM.

### Evidence Information

Capture your username, hostname, and date in your evidence screenshots:

```bash
whoami
hostname
date
```

Include the relevant experiment commands, times, screenshots, and matching history lines in the `evidence/stress-diary/` folder.

## Troubleshooting

- Port 8080 already in use: Change the left side of `"8080:80"` in `docker-compose.yml`.
- Temperature unavailable: This is normal on some laptops and virtual machines. Use an additional metric if allowed by the assignment and explain the limitation in `DESIGN.md`.
- No authentication log: Check your Linux distribution's journal or authentication logging configuration. An empty file does not necessarily mean there were no failed logins.
- Blank dashboard: Wait 10–20 seconds for the first samples, then inspect the Docker Compose service logs.
- WSL metrics: Docker may report WSL virtual machine metrics instead of all Windows host metrics. Explain this limitation in your report.

## Team Ownership

Complete this section with the actual team members' names and responsibilities before submission.

- Senses / Collector:
- Face / Web:
- Brain:
- Guard-Dog:
- Creature Design and Mood-Face Artists: