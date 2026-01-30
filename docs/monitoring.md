# Backend Health Monitoring Guide

## Overview
This guide demonstrates the automated health monitoring system that checks backend server status every minute.

## Monitoring Configuration
- **Script Location**: `/usr/local/bin/monitor_backends.sh`
- **Log File**: `/var/log/backend_health.log`
- **Check Interval**: Every 1 minute (cron)
- **Health Endpoint**: `/health`
- **Timeout**: 5 seconds per check
- **Method**: HTTP GET request to backend private IPs

## Pre-Test Setup

### Set Environment Variables
```bash
cd /workspaces/Project-3-HA-WebApp/ansible

LB_IP=$(grep -A1 "\[lb\]" inventory/hosts.ini | grep ansible_host | cut -d'=' -f2)
WEB1_IP=$(grep "web-1" inventory/hosts.ini | cut -d'=' -f2)
WEB2_IP=$(grep "web-2" inventory/hosts.ini | cut -d'=' -f2)
WEB3_IP=$(grep "web-3" inventory/hosts.ini | cut -d'=' -f2)

echo "Load Balancer: $LB_IP"
echo "Backend 1: $WEB1_IP"
echo "Backend 2: $WEB2_IP"
echo "Backend 3: $WEB3_IP"
```

---

## Test 1: Verify Monitoring Script

### Check Script Exists
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'ls -la /usr/local/bin/monitor_backends.sh'
```

**Expected Output**:
```
-rwxr-xr-x. 1 root root 1234 Jan 27 09:20 /usr/local/bin/monitor_backends.sh
```

### View Script Content
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'cat /usr/local/bin/monitor_backends.sh'
```

**Expected Output**: Should show the bash script with backend IPs and health check logic

### Check Cron Job
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo crontab -l | grep monitor'
```

**Expected Output**:
```
* * * * * /usr/local/bin/monitor_backends.sh >> /var/log/backend_health.log 2>&1
```

---

## Test 2: Manual Script Execution

### Run Monitoring Script Manually
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo /usr/local/bin/monitor_backends.sh'
```

**Expected Output**:
```
=========================================
[2026-01-30 12:00:00] Starting health check for 3 backends
=========================================
[2026-01-30 12:00:00] Backend 10.0.1.224 - Status: UP (HTTP 200)
[2026-01-30 12:00:00] Backend 10.0.2.83 - Status: UP (HTTP 200)
[2026-01-30 12:00:00] Backend 10.0.1.250 - Status: UP (HTTP 200)
[2026-01-30 12:00:00] Health check complete: 3/3 backends healthy
```

---

## Test 3: View Monitoring Log

### Check Log File Exists
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'ls -la /var/log/backend_health.log'
```

**Expected Output**:
```
-rw-r--r--. 1 root root 15234 Jan 30 12:00 /var/log/backend_health.log
```

### View Recent Log Entries
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -30 /var/log/backend_health.log'
```

**Expected Output**:
```
=========================================
[2026-01-30 11:59:01] Starting health check for 3 backends
=========================================
[2026-01-30 11:59:01] Backend 10.0.1.224 - Status: UP (HTTP 200)
[2026-01-30 11:59:01] Backend 10.0.2.83 - Status: UP (HTTP 200)
[2026-01-30 11:59:01] Backend 10.0.1.250 - Status: UP (HTTP 200)
[2026-01-30 11:59:01] Health check complete: 3/3 backends healthy

=========================================
[2026-01-30 12:00:01] Starting health check for 3 backends
=========================================
[2026-01-30 12:00:01] Backend 10.0.1.224 - Status: UP (HTTP 200)
[2026-01-30 12:00:01] Backend 10.0.2.83 - Status: UP (HTTP 200)
[2026-01-30 12:00:01] Backend 10.0.1.250 - Status: UP (HTTP 200)
[2026-01-30 12:00:01] Health check complete: 3/3 backends healthy
```

📸 **Screenshot**: `project3_part5_monitor_log.png` - Shows all backends healthy

---

## Test 4: Backend Failure Detection

### Stop Backend Service (web-1)
```bash
echo "Stopping web-1..."
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl stop nginx'
```

### Verify Service is Down
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx | grep Active'
```

**Expected Output**: `Active: inactive (dead)`

### Wait for Monitoring Cycle
```bash
echo "Waiting 65 seconds for next monitoring cycle..."
sleep 65
```

### Check Log for Failure Detection
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -20 /var/log/backend_health.log'
```

**Expected Output**:
```
=========================================
[2026-01-30 12:05:01] Starting health check for 3 backends
=========================================
[2026-01-30 12:05:01] Backend 10.0.1.224 - Status: DOWN (HTTP 000)
[2026-01-30 12:05:01] Backend 10.0.2.83 - Status: UP (HTTP 200)
[2026-01-30 12:05:01] Backend 10.0.1.250 - Status: UP (HTTP 200)
[2026-01-30 12:05:01] Health check complete: 2/3 backends healthy
```

📸 **Screenshot**: `project3_part5_monitor_log_failure.png` - Shows web-1 DOWN

---

## Test 5: Backend Recovery Detection

### Restart Backend Service (web-1)
```bash
echo "Starting web-1..."
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl start nginx'
```

### Verify Service is Running
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx | grep Active'
```

**Expected Output**: `Active: active (running)`

### Wait for Monitoring Cycle
```bash
echo "Waiting 65 seconds for next monitoring cycle..."
sleep 65
```

### Check Log for Recovery Detection
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -20 /var/log/backend_health.log'
```

**Expected Output**:
```
=========================================
[2026-01-30 12:07:01] Starting health check for 3 backends
=========================================
[2026-01-30 12:07:01] Backend 10.0.1.224 - Status: UP (HTTP 200)
[2026-01-30 12:07:01] Backend 10.0.2.83 - Status: UP (HTTP 200)
[2026-01-30 12:07:01] Backend 10.0.1.250 - Status: UP (HTTP 200)
[2026-01-30 12:07:01] Health check complete: 3/3 backends healthy
```

📸 **Screenshot**: `project3_part5_monitor_log_recovery.png` - Shows all backends UP again

---

## Test 6: Multiple Backend Failures

### Stop Multiple Backends
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl stop nginx'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl stop nginx'
```

### Wait and Check Log
```bash
sleep 65
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -10 /var/log/backend_health.log'
```

**Expected Output**:
```
[2026-01-30 12:10:01] Backend 10.0.1.224 - Status: DOWN (HTTP 000)
[2026-01-30 12:10:01] Backend 10.0.2.83 - Status: DOWN (HTTP 000)
[2026-01-30 12:10:01] Backend 10.0.1.250 - Status: UP (HTTP 200)
[2026-01-30 12:10:01] Health check complete: 1/3 backends healthy
```

### Restore All Services
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl start nginx'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl start nginx'
```

---

## Test 7: Real-Time Log Monitoring

### Watch Logs in Real-Time
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -f /var/log/backend_health.log'
```

**Expected Behavior**: 
- New entries appear every minute
- Shows timestamp, backend IP, status, and HTTP code
- Updates continuously (Ctrl+C to exit)

---

## Test 8: Log Analysis

### Count Total Health Checks
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -c "Starting health check" /var/log/backend_health.log'
```

### Count Failures for Specific Backend
```bash
# Replace with actual backend IP
BACKEND_IP="10.0.1.224"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP "sudo grep '$BACKEND_IP.*DOWN' /var/log/backend_health.log | wc -l"
```

### View Only Failed Checks
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep "Status: DOWN" /var/log/backend_health.log | tail -20'
```

### View Health Check Summary
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep "Health check complete" /var/log/backend_health.log | tail -10'
```

**Expected Output**:
```
[2026-01-30 11:55:01] Health check complete: 3/3 backends healthy
[2026-01-30 11:56:01] Health check complete: 3/3 backends healthy
[2026-01-30 11:57:01] Health check complete: 2/3 backends healthy
[2026-01-30 11:58:01] Health check complete: 2/3 backends healthy
[2026-01-30 11:59:01] Health check complete: 3/3 backends healthy
```

---

## Monitoring Script Logic

### Script Exit Codes
```bash
# Test script exit code
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo /usr/local/bin/monitor_backends.sh; echo "Exit code: $?"'
```

**Expected Exit Codes**:
- `0` = At least one backend is healthy
- `1` = All backends are down

---

## Summary of Monitoring Features

| Feature | Details |
|---------|---------|
| Check Frequency | Every 1 minute (cron) |
| Health Endpoint | `/health` on each backend |
| Timeout | 5 seconds per check |
| Log Location | `/var/log/backend_health.log` |
| Success Criteria | HTTP 200 response |
| Failure Detection | Timeout or non-200 response |
| Log Retention | Manual (no rotation configured) |

## Monitoring Timeline Example
```
12:00 - All backends UP (3/3)
12:01 - All backends UP (3/3)
12:02 - web-1 stopped
12:03 - web-1 DOWN detected (2/3)
12:04 - web-1 still DOWN (2/3)
12:05 - web-1 restarted
12:06 - web-1 UP detected (3/3)
12:07 - All backends UP (3/3)
```
