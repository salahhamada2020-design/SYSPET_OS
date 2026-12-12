# SysPet Design Decisions

Complete this with decisions your team actually makes. The values below are initial implementation defaults, not measurements from your machines.

## A. Log format
CSV with a header: `epoch,timestamp,cpu_percent,memory_percent,disk_free_percent,net_rx_bytes,net_tx_bytes,temperature_c`.

Why: easy to inspect using Bash, AWK, Python, Excel or JavaScript.

## B. Thresholds
Initial defaults: CPU tired at 70%, free disk hungry at 15%, temperature feverish at 80°C. Sleeping is based on low CPU for several samples.

**Team action:** run stress diary experiments and tune these thresholds using your own recorded baseline. Document evidence and changes here.

## C. Personality
Creature name: [choose and register with TA]
Personality / speaking style: [write your team's original idea]
Habit: [write one original habit]

## D. Extra metric
Default extra metric: network receive/transmit byte counters. In a VM where temperature is unavailable, explain the extra metric used by your team.

## E. Report style
Dashboard includes a current status, metric cards, recent alerts, prediction and a last-hour history chart.

## Alternatives considered
For each component, add alternatives, your choice, and why:
- Collector:
- History:
- Prediction:
- Security:
- Web:
- Containers:
