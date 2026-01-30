# Caching Testing Guide

## Overview
This guide demonstrates Nginx proxy caching on the load balancer for static content optimization.

## Cache Configuration
- **Cache Path**: `/var/cache/nginx/`
- **Cache Zone**: `my_cache` (10MB)
- **Max Size**: 100MB
- **Inactive Time**: 60 minutes
- **Valid Time**: 10 minutes for 200 responses
- **Cached Content**: `.jpg`, `.jpeg`, `.png`, `.gif`, `.ico`, `.css`, `.js`, `.svg`, `.woff`, `.woff2`, `.ttf`, `.eot`, `.txt`

## Pre-Test Setup

### Set Environment Variables
```bash
cd /workspaces/Project-3-HA-WebApp/ansible

LB_IP=$(grep -A1 "\[lb\]" inventory/hosts.ini | grep ansible_host | cut -d'=' -f2)
WEB1_IP=$(grep "web-1" inventory/hosts.ini | cut -d'=' -f2)
WEB2_IP=$(grep "web-2" inventory/hosts.ini | cut -d'=' -f2)
WEB3_IP=$(grep "web-3" inventory/hosts.ini | cut -d'=' -f2)

echo "Load Balancer: $LB_IP"
echo "Web-1: $WEB1_IP"
echo "Web-2: $WEB2_IP"
echo "Web-3: $WEB3_IP"
```

### Create Test File
```bash
# Create static test file on all backend servers
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'echo "Static content v1.0" | sudo tee /usr/share/nginx/html/static.txt'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'echo "Static content v1.0" | sudo tee /usr/share/nginx/html/static.txt'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB3_IP 'echo "Static content v1.0" | sudo tee /usr/share/nginx/html/static.txt'
```

**Expected Output**: `Static content v1.0` (three times)

---

## Test 1: Cache MISS (First Request)

### Clear Cache
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo rm -rf /var/cache/nginx/*'
```

### Verify Cache is Empty
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -la /var/cache/nginx/'
```

**Expected Output**:
```
total 0
drwxr-xr-x. 2 nginx nginx   6 Jan 30 05:00 .
drwxr-xr-x. 3 root  root   24 Jan 27 09:00 ..
```

### Make First Request
```bash
curl -skI https://$LB_IP/static.txt
```

**Expected Output**:
```
HTTP/2 200 
server: nginx/1.24.0
date: Thu, 30 Jan 2026 12:00:00 GMT
content-type: text/plain
content-length: 20
last-modified: Thu, 30 Jan 2026 11:00:00 GMT
x-cache-status: MISS
x-upstream-server: 10.0.x.x:80
expires: Thu, 30 Jan 2026 13:00:00 GMT
cache-control: max-age=3600
```

Shows X-Cache-Status: MISS

### Check Cache Directory After First Request
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -lR /var/cache/nginx/'
```

**Expected Output**:
```
/var/cache/nginx/:
drwx------. 3 nginx nginx 16 Jan 30 12:00 0

/var/cache/nginx/0:
drwx------. 2 nginx nginx 46 Jan 30 12:00 27

/var/cache/nginx/0/27:
-rw-------. 1 nginx nginx 625 Jan 30 12:00 9ccb90566b9def655269147263962270
```

---

## Test 2: Cache HIT (Second Request)

### Make Second Request
```bash
curl -skI https://$LB_IP/static.txt
```

**Expected Output**:
```
HTTP/2 200 
server: nginx/1.24.0
date: Thu, 30 Jan 2026 12:01:00 GMT
content-type: text/plain
content-length: 20
last-modified: Thu, 30 Jan 2026 11:00:00 GMT
x-cache-status: HIT
x-upstream-server: 10.0.x.x:80
expires: Thu, 30 Jan 2026 13:00:00 GMT
cache-control: max-age=3600
```

Shows X-Cache-Status: HIT

### Verify Cache File Timestamp Unchanged
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -lR /var/cache/nginx/'
```

**Expected Output**: Same cache file with unchanged timestamp (proves served from cache)

Shows cache directory structure

---

## Test 3: Using Access Logs for Verification

### Clear Logs and Cache
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo rm -rf /var/cache/nginx/* && sudo truncate -s 0 /var/log/nginx/access.log'
```

### First Request
```bash
curl -sk https://$LB_IP/static.txt > /dev/null
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -1 /var/log/nginx/access.log'
```

**Expected Output**:
```
20.192.21.54 - - [30/Jan/2026:12:00:00 +0000] "GET /static.txt HTTP/2.0" 200 20 "-" "curl/8.5.0" "-" upstream=10.0.1.224:80 cache_status=MISS
```

### Second Request
```bash
curl -sk https://$LB_IP/static.txt > /dev/null
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -1 /var/log/nginx/access.log'
```

**Expected Output**:
```
20.192.21.54 - - [30/Jan/2026:12:00:05 +0000] "GET /static.txt HTTP/2.0" 200 20 "-" "curl/8.5.0" "-" upstream=10.0.1.224:80 cache_status=HIT
```

---

## Test 4: Cache Invalidation

### Update Content on Backend
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'echo "Static content v2.0 - UPDATED" | sudo tee /usr/share/nginx/html/static.txt'
```

### Request Still Serves Cached Version
```bash
curl -sk https://$LB_IP/static.txt
```

**Expected Output**: `Static content v1.0` (old cached version)

### Clear Cache
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo rm -rf /var/cache/nginx/*'
```

### Request Now Serves New Version
```bash
curl -sk https://$LB_IP/static.txt
```

**Expected Output**: `Static content v2.0 - UPDATED` (new version)

---

## Cleanup
```bash
# Remove test file from all backends
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo rm -f /usr/share/nginx/html/static.txt'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB2_IP 'sudo rm -f /usr/share/nginx/html/static.txt'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB3_IP 'sudo rm -f /usr/share/nginx/html/static.txt'

# Clear cache
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo rm -rf /var/cache/nginx/*'
```

---

## Summary of Expected Results

| Test | Command | Expected cache_status | Cache Files |
|------|---------|----------------------|-------------|
| First Request | `curl -skI https://$LB_IP/static.txt` | MISS | Created |
| Second Request | `curl -skI https://$LB_IP/static.txt` | HIT | Unchanged |
| After Cache Clear | `curl -skI https://$LB_IP/static.txt` | MISS | Re-created |
