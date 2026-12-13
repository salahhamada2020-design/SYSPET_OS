# SysPet - Decision Log

This file explains the main technical decisions made during the SysPet project.

## 1. Data Collection (Senses)

Options considered: Reading system information using Bash commands or using a separate monitoring application.

Our choice: Bash scripts using system commands and files.

Reason: Bash allows us to collect real system information directly from Linux and save it in a simple format.

## 2. Data Storage

Options considered: CSV, JSON and a database.

Our choice: CSV for history and JSON for current readings and dashboard data.

Reason: CSV is simple to append to, while JSON is easy to read using JavaScript.

## 3. Prediction (Brain)

Options considered: A moving average or a more complex prediction model.

Our choice: A moving average based on recent CPU readings.

Reason: It is simple, understandable and suitable for the available history data.

## 4. Security (Guard-Dog)

Options considered: Monitoring selected system security events or using a full security monitoring system.

Our choice: Bash scripts that check security events, listening ports and high-CPU processes.

Reason: These checks are lightweight and demonstrate basic system security monitoring.

## 5. Dashboard (Face)

Options considered: A web framework or plain HTML, CSS and JavaScript.

Our choice: HTML, CSS and JavaScript.

Reason: These technologies are lightweight and allow us to display live metrics, alerts, predictions and the pet's mood.

## 6. Project Organization

Options considered: Keeping all code in one script or separating it into components.

Our choice: Separate folders for collector, brain, web and guard.

Reason: Each component has a clear responsibility, making the project easier to understand, test and maintain.

## 7. Version Control

Our choice: Git and GitHub with separate branches and Pull Requests.

Reason: This helps organize teamwork, review changes and keep the main branch stable.