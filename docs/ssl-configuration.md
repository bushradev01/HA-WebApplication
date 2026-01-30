# SSL/TLS Configuration and Testing Guide

## Overview
This guide demonstrates SSL/TLS termination on the Nginx load balancer using self-signed certificates.

## SSL Configuration Details
- **Certificate Type**: Self-signed X.509
- **Key Algorithm**: RSA 2048-bit
- **Certificate Validity**: 365 days
- **Certificate Location**: `/etc/nginx/ssl/`
- **Protocols**: TLSv1.2, TLSv1.3
- **Ciphers**: HIGH:!aNULL:!MD5
- **DH Parameters**: 2048-bit

## Pre-Test Setup

### Set Environment Variables
```bash
cd /workspaces/Project-3-HA-WebApp/ansible

LB_IP=$(grep -A1 "\[lb\]" inventory/hosts.ini | grep ansible_host | cut -d'=' -f2)

echo "Load Balancer IP: $LB_IP"
```

---

## Test 1: HTTP to HTTPS Redirect

### Test HTTP Request
```bash
curl -I http://$LB_IP/
```

**Expected Output**:
```
HTTP/1.1 301 Moved Permanently
Server: nginx/1.24.0
Date: Thu, 30 Jan 2026 12:00:00 GMT
Content-Type: text/html
Content-Length: 169
Connection: keep-alive
Location: https://3.29.231.104/
```

**Key Points**:
- ✅ Status: `301 Moved Permanently`
- ✅ Location header points to HTTPS

📸 **Screenshot**: `project3_part5_http_redirect.png` - Shows 301 redirect

### Test with Verbose Output
```bash
curl -v http://$LB_IP/ 2>&1 | grep -E "HTTP|Location"
```

**Expected Output**:
```
< HTTP/1.1 301 Moved Permanently
< Location: https://3.29.231.104/
```

---

## Test 2: HTTPS Connection

### Test HTTPS Request
```bash
curl -skI https://$LB_IP/
```

**Expected Output**:
```
HTTP/2 200 
server: nginx/1.24.0
date: Thu, 30 Jan 2026 12:00:00 GMT
content-type: text/html; charset=utf-8
x-cache-status: BYPASS
x-upstream-server: 10.0.1.224:80
```

**Key Points**:
- ✅ Protocol: `HTTP/2` (shows SSL/TLS is working)
- ✅ Status: `200 OK`

### Verify SSL/TLS Handshake
```bash
curl -vsk https://$LB_IP/ 2>&1 | grep -E "SSL|TLS|subject|issuer"
```

**Expected Output**:
```
* TLSv1.3 (OUT), TLS handshake, Client hello (1):
* TLSv1.3 (IN), TLS handshake, Server hello (2):
* TLSv1.3 (IN), TLS handshake, Encrypted Extensions (8):
* TLSv1.3 (IN), TLS handshake, Certificate (11):
* TLSv1.3 (IN), TLS handshake, CERT verify (15):
* TLSv1.3 (IN), TLS handshake, Finished (20):
* SSL connection using TLSv1.3 / TLS_AES_256_GCM_SHA384
```

---

## Test 3: Certificate Details

### View Certificate Information
```bash
echo | openssl s_client -connect $LB_IP:443 -servername $LB_IP 2>/dev/null | openssl x509 -noout -text | head -40
```

**Expected Output**:
```
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number:
            4a:e2:3f:68:7b:c1:49:a8:90:5f:62:3d:ef:1a:2c:b3:f8:9d:0e:7f
        Signature Algorithm: sha256WithRSAEncryption
        Issuer: C = AE, ST = Dubai, L = Dubai, O = HA-WebApp, CN = 3.29.231.104
        Validity
            Not Before: Jan 27 09:15:30 2026 GMT
            Not After : Jan 27 09:15:30 2027 GMT
        Subject: C = AE, ST = Dubai, L = Dubai, O = HA-WebApp, CN = 3.29.231.104
        Subject Public Key Info:
            Public Key Algorithm: rsaEncryption
                Public-Key: (2048 bit)
                Modulus:
                    00:c5:8a:3b:...
                Exponent: 65537 (0x10001)
        X509v3 extensions:
            X509v3 Subject Key Identifier: 
                A8:7F:2E:...
            X509v3 Authority Key Identifier: 
                A8:7F:2E:...
            X509v3 Basic Constraints: critical
                CA:FALSE
    Signature Algorithm: sha256WithRSAEncryption
```

**Key Points to Verify**:
- ✅ Issuer and Subject match (self-signed)
- ✅ CN (Common Name) = Load Balancer IP
- ✅ Valid date range (365 days)
- ✅ Public Key: RSA 2048 bit

📸 **Screenshot**: `project3_part5_ssl_certificate.png` - Shows certificate details

### View Certificate Subject and Dates Only
```bash
echo | openssl s_client -connect $LB_IP:443 -servername $LB_IP 2>/dev/null | openssl x509 -noout -subject -dates
```

**Expected Output**:
```
subject=C = AE, ST = Dubai, L = Dubai, O = HA-WebApp, CN = 3.29.231.104
notBefore=Jan 27 09:15:30 2026 GMT
notAfter=Jan 27 09:15:30 2027 GMT
```

### Verify Certificate on Load Balancer
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo openssl x509 -in /etc/nginx/ssl/nginx-selfsigned.crt -noout -subject -dates -issuer'
```

**Expected Output**:
```
subject=C = AE, ST = Dubai, L = Dubai, O = HA-WebApp, CN = 3.29.231.104
notBefore=Jan 27 09:15:30 2026 GMT
notAfter=Jan 27 09:15:30 2027 GMT
issuer=C = AE, ST = Dubai, L = Dubai, O = HA-WebApp, CN = 3.29.231.104
```

---

## Test 4: SSL Files Verification

### Check SSL Files Exist
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -la /etc/nginx/ssl/'
```

**Expected Output**:
```
total 12
drwxr-xr-x. 2 root  root   75 Jan 27 09:15 .
drwxr-xr-x. 4 root  root   50 Jan 27 09:00 ..
-rw-------. 1 root  root  424 Jan 27 09:15 dhparam.pem
-rw-------. 1 root  root 1358 Jan 27 09:15 nginx-selfsigned.crt
-rw-------. 1 root  root 1704 Jan 27 09:15 nginx-selfsigned.key
```

**Key Points**:
- ✅ All three files present
- ✅ Correct permissions (600 for key files)

### Verify Certificate and Key Match
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP '
CERT_MD5=$(sudo openssl x509 -noout -modulus -in /etc/nginx/ssl/nginx-selfsigned.crt | openssl md5)
KEY_MD5=$(sudo openssl rsa -noout -modulus -in /etc/nginx/ssl/nginx-selfsigned.key | openssl md5)
echo "Certificate MD5: $CERT_MD5"
echo "Key MD5: $KEY_MD5"
if [ "$CERT_MD5" = "$KEY_MD5" ]; then
    echo "✓ Certificate and key match"
else
    echo "✗ Certificate and key DO NOT match"
fi
'
```

**Expected Output**:
```
Certificate MD5: (stdin)= a1b2c3d4e5f6...
Key MD5: (stdin)= a1b2c3d4e5f6...
✓ Certificate and key match
```

---

## Test 5: SSL/TLS Protocol and Cipher Testing

### Check Supported Protocols
```bash
echo "Testing TLS 1.2:"
openssl s_client -connect $LB_IP:443 -tls1_2 </dev/null 2>&1 | grep "Protocol"

echo "Testing TLS 1.3:"
openssl s_client -connect $LB_IP:443 -tls1_3 </dev/null 2>&1 | grep "Protocol"
```

**Expected Output**:
```
Testing TLS 1.2:
    Protocol  : TLSv1.2
Testing TLS 1.3:
    Protocol  : TLSv1.3
```

### Check Cipher Suite
```bash
echo | openssl s_client -connect $LB_IP:443 2>/dev/null | grep "Cipher"
```

**Expected Output**:
```
Cipher    : TLS_AES_256_GCM_SHA384
```

---

## Test 6: Browser Testing (Manual)

### Steps for Browser Testing:
1. Open browser and navigate to: `http://<LB_IP>`
2. Verify automatic redirect to HTTPS
3. Click on padlock icon in address bar
4. View certificate details

**Expected Observations**:
- ✅ Browser shows "Not Secure" or "Your connection is not private" (expected for self-signed)
- ✅ Can proceed to site (accept risk)
- ✅ Certificate details match server configuration
- ✅ Issuer = Subject (self-signed indicator)

---

## Nginx SSL Configuration Reference

### Current Configuration in `/etc/nginx/nginx.conf`:
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A15 "SSL configuration" /etc/nginx/nginx.conf'
```

**Expected Output**:
```nginx
# SSL configuration
ssl_certificate /etc/nginx/ssl/nginx-selfsigned.crt;
ssl_certificate_key /etc/nginx/ssl/nginx-selfsigned.key;
ssl_dhparam /etc/nginx/ssl/dhparam.pem;

ssl_protocols TLSv1.2 TLSv1.3;
ssl_ciphers HIGH:!aNULL:!MD5;
ssl_prefer_server_ciphers on;

ssl_session_cache shared:SSL:10m;
ssl_session_timeout 10m;
```

---

## Summary of SSL/TLS Features

| Feature | Status | Details |
|---------|--------|---------|
| HTTP→HTTPS Redirect | ✅ Enabled | 301 redirect on port 80 |
| SSL Certificate | ✅ Self-signed | RSA 2048-bit, 365 days |
| TLS Protocols | ✅ TLSv1.2, TLSv1.3 | Modern protocols only |
| Strong Ciphers | ✅ HIGH:!aNULL:!MD5 | Secure cipher suites |
| DH Parameters | ✅ 2048-bit | Enhanced security |
| Session Cache | ✅ 10MB, 10min | Performance optimization |
