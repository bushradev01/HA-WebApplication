# High Availability Testing Guide

## Overview
This guide demonstrates failover behavior with primary servers (web-1, web-2) and backup server (web-3).

## Architecture
- **Primary Servers**: web-1, web-2 (round-robin load balancing)
- **Backup Server**: web-3 (only activated when both primaries fail)
- **Health Check**: Max 3 failures, 30-second timeout

## Pre-Test Setup

### Set Environment Variables
```bash
cd /workspaces/Project-3-HA-WebApp/ansible

LB_IP=$(grep -A1 "\[lb\]" inventory/hosts.ini | grep ansible_host | cut -d'=' -f2)
WEB1_IP=$(grep "web-1" inventory/hosts.ini | cut -d'=' -f2)
WEB2_IP=$(grep "web-2" inventory/hosts.ini | cut -d'=' -f2)
WEB3_IP=$(grep "web-3" inventory/hosts.ini | cut -d'=' -f2)

echo "================================================"
echo "High Availability Test Environment"
echo "================================================"
echo "Load Balancer: $LB_IP"
echo "Web Server 1:  $WEB1_IP"
echo "Web Server 2:  $WEB2_IP"
echo "Web Server 3:  $WEB3_IP (BACKUP)"
echo "================================================"
```

### Ensure All Services Are Running
```bash
# Check status of all backend servers
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx | grep Active'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl status nginx | grep Active'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB3_IP 'sudo systemctl status nginx | grep Active'
```

**Expected Output**: All showing `Active: active (running)`

---

## Test 1: Normal Operation (Both Primary Servers Active)

### Test Load Balancing
```bash
echo "Testing normal load balancing (10 requests):"
for i in {1..10}; do 
    echo -n "Request $i: "
    curl -sk https://$LB_IP/ 2>/dev/null | grep -m1 -o "web-[1-3]"
    sleep 0.3
done
```

**Expected Output**:
```
Request 1: web-1
Request 2: web-2
Request 3: web-1
Request 4: web-2
Request 5: web-1
Request 6: web-2
Request 7: web-1
Request 8: web-2
Request 9: web-1
Request 10: web-2
```

**Note**: May show batches like `web-1, web-1, web-1, web-2, web-2, web-2` due to connection pooling - this is normal!

### Verify web-3 is NOT Serving Traffic
```bash
for i in {1..10}; do curl -sk https://$LB_IP/ 2>/dev/null | grep -m1 -o "web-[1-3]"; done | grep "web-3"
```

**Expected Output**: (empty - no web-3)

📸 **Screenshot**: `project3_part5_normal_operation.png` - Shows only web-1 and web-2

---

## Test 2: Stop web-1 (Single Primary Failure)

### Stop Nginx on web-1
```bash
echo "Stopping Nginx on web-1..."
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl stop nginx'
```

### Verify web-1 is Down
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx | grep Active'
```

**Expected Output**: `Active: inactive (dead)`

### Test Traffic (Should Only Use web-2)
```bash
echo "Testing with web-1 down (10 requests):"
for i in {1..10}; do 
    echo -n "Request $i: "
    curl -sk https://$LB_IP/ 2>/dev/null | grep -m1 -o "web-[1-3]"
    sleep 0.3
done
```

**Expected Output**:
```
Request 1: web-2
Request 2: web-2
Request 3: web-2
Request 4: web-2
Request 5: web-2
Request 6: web-2
Request 7: web-2
Request 8: web-2
Request 9: web-2
Request 10: web-2
```

📸 **Screenshot**: `project3_part5_web1_stopped.png` - Shows only web-2 responding

---

## Test 3: Stop web-2 (Both Primaries Down - Backup Activates)

### Stop Nginx on web-2
```bash
echo "Stopping Nginx on web-2..."
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl stop nginx'
```

### Verify Both Primaries are Down
```bash
echo "web-1 status:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx | grep Active'
echo "web-2 status:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl status nginx | grep Active'
```

**Expected Output**: Both showing `Active: inactive (dead)`

### Test Traffic (Should Use web-3 Backup)
```bash
echo "Testing with both primaries down - backup should activate (10 requests):"
for i in {1..10}; do 
    echo -n "Request $i: "
    curl -sk https://$LB_IP/ 2>/dev/null | grep -m1 -o "web-[1-3]"
    sleep 0.3
done
```

**Expected Output**:
```
Request 1: web-3
Request 2: web-3
Request 3: web-3
Request 4: web-3
Request 5: web-3
Request 6: web-3
Request 7: web-3
Request 8: web-3
Request 9: web-3
Request 10: web-3
```

📸 **Screenshot**: `project3_part5_backup_activated.png` - Shows only web-3 (backup) responding

---

## Test 4: Restore Services (Return to Normal)

### Start Nginx on web-1
```bash
echo "Starting Nginx on web-1..."
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl start nginx'
```

### Start Nginx on web-2
```bash
echo "Starting Nginx on web-2..."
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl start nginx'
```

### Verify All Services Running
```bash
echo "web-1 status:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx | grep Active'
echo "web-2 status:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo systemctl status nginx | grep Active'
echo "web-3 status:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB3_IP 'sudo systemctl status nginx | grep Active'
```

**Expected Output**: All showing `Active: active (running)`

### Wait for Health Check Recovery
```bash
echo "Waiting 5 seconds for health checks to pass..."
sleep 5
```

### Test Traffic (Should Return to web-1 and web-2)
```bash
echo "Testing after restoration (10 requests):"
for i in {1..10}; do 
    echo -n "Request $i: "
    curl -sk https://$LB_IP/ 2>/dev/null | grep -m1 -o "web-[1-3]"
    sleep 0.3
done
```

**Expected Output**:
```
Request 1: web-1
Request 2: web-2
Request 3: web-1
Request 4: web-2
Request 5: web-1
Request 6: web-2
Request 7: web-1
Request 8: web-2
Request 9: web-1
Request 10: web-2
```

**IMPORTANT**: Should show web-1 and web-2 ONLY, NO web-3

📸 **Screenshot**: `project3_part5_services_restored.png` - Shows web-1 and web-2, backup deactivated

---

## Test 5: Verify Using Access Logs

### Check Which Backends Served Recent Requests
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -20 /var/log/nginx/access.log | grep -o "upstream=[^ ]*"'
```

**Expected Output**:
```
upstream=10.0.1.224:80
upstream=10.0.2.83:80
upstream=10.0.1.224:80
upstream=10.0.2.83:80
```

(Should show only the two primary backend IPs)

---

## Summary of Failover Behavior

| Scenario | web-1 | web-2 | web-3 | Expected Behavior |
|----------|-------|-------|-------|-------------------|
| Normal | ✅ UP | ✅ UP | ✅ UP | Traffic to web-1 & web-2 only |
| web-1 Down | ❌ DOWN | ✅ UP | ✅ UP | Traffic to web-2 only |
| Both Down | ❌ DOWN | ❌ DOWN | ✅ UP | Traffic to web-3 (backup) |
| Restored | ✅ UP | ✅ UP | ✅ UP | Traffic returns to web-1 & web-2 |
