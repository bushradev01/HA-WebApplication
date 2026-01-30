# Troubleshooting Guide

## Common Issues and Solutions

---

## 1. Load Balancing Issues

### Problem: Always seeing the same backend server

**Symptoms**:
- Browser always shows web-1 or web-2
- No alternation between servers

**Diagnosis**:
```bash
# Check Nginx upstream configuration
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo cat /etc/nginx/nginx.conf | grep -A10 "upstream backend"'

# Check access logs
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -20 /var/log/nginx/access.log | grep -o "upstream=[^ ]*"'
```

**Solutions**:
1. **Clear browser cache**: Ctrl+Shift+Delete
2. **Verify backend IPs match actual private IPs**:
```bash
   ansible web -i inventory/hosts.ini -m setup -a "filter=ansible_default_ipv4" | grep address
```
3. **Check caching is disabled for HTML**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A5 "location /" /etc/nginx/nginx.conf | grep cache'
```
   Should see: `proxy_no_cache 1` and `proxy_cache_bypass 1`

4. **Reload Nginx**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo systemctl reload nginx'
```

---

### Problem: Backup server (web-3) serving traffic when primaries are up

**Symptoms**:
- Seeing web-3 in normal operation
- Should only see web-1 and web-2

**Diagnosis**:
```bash
# Check upstream configuration
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A8 "upstream backend" /etc/nginx/nginx.conf'
```

**Solution**:
Verify web-3 has `backup` directive:
```nginx
server 10.0.x.x:80 backup;
```

If missing, reconfigure:
```bash
ansible-playbook playbooks/configure-lb.yml -i inventory/hosts.ini
```

---

## 2. SSL/TLS Issues

### Problem: HTTP not redirecting to HTTPS

**Symptoms**:
- HTTP stays on port 80
- No automatic redirect

**Diagnosis**:
```bash
# Check HTTP server block
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A5 "listen.*80" /etc/nginx/nginx.conf'

# Test manually
curl -I http://$LB_IP/
```

**Solution**:
Ensure HTTP server block has redirect:
```nginx
server {
    listen 80;
    return 301 https://$host$request_uri;
}
```

Reconfigure if needed:
```bash
ansible-playbook playbooks/configure-lb.yml -i inventory/hosts.ini
```

---

### Problem: SSL certificate warnings in browser

**Symptoms**:
- "Your connection is not private"
- "NET::ERR_CERT_AUTHORITY_INVALID"

**Diagnosis**:
```bash
# Check certificate
echo | openssl s_client -connect $LB_IP:443 2>/dev/null | openssl x509 -noout -issuer -subject
```

**Solution**:
This is **expected behavior** for self-signed certificates. Users must:
1. Click "Advanced"
2. Click "Proceed to site" or "Accept risk"

For production, use:
- Let's Encrypt (free)
- Commercial CA certificate

---

### Problem: SSL handshake failures

**Diagnosis**:
```bash
# Check SSL configuration
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo nginx -t'

# Check SSL files
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -la /etc/nginx/ssl/'

# Test SSL connection
openssl s_client -connect $LB_IP:443 -servername $LB_IP
```

**Solution**:
1. **Regenerate certificates**:
```bash
   ansible-playbook playbooks/configure-lb.yml -i inventory/hosts.ini --tags lb
```

2. **Check file permissions**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo chmod 600 /etc/nginx/ssl/*.key'
```

---

## 3. Caching Issues

### Problem: Cache not working (always MISS)

**Symptoms**:
- Every request shows MISS
- Cache directory empty

**Diagnosis**:
```bash
# Check cache configuration
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A5 "proxy_cache_path" /etc/nginx/nginx.conf'

# Check cache directory permissions
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -la /var/cache/nginx/'

# Check location blocks
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A10 "location.*\.(jpg\|txt)" /etc/nginx/nginx.conf'
```

**Solutions**:
1. **Create cache directory**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo mkdir -p /var/cache/nginx && sudo chown -R nginx:nginx /var/cache/nginx'
```

2. **Reload Nginx**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo systemctl reload nginx'
```

3. **Test with static file**:
```bash
   curl -skI https://$LB_IP/static.txt
```

---

### Problem: Cache headers not showing

**Diagnosis**:
```bash
# Check full headers
curl -skI https://$LB_IP/static.txt

# Check Nginx error log
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -50 /var/log/nginx/error.log'
```

**Solution**:
Headers may not appear if:
1. File doesn't match caching regex (must be .txt, .css, .js, etc.)
2. Using `proxy_cache_bypass 1` (check location block)

Use access logs instead:
```bash
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -20 /var/log/nginx/access.log'
```

Look for `cache_status=MISS` or `cache_status=HIT`

---

## 4. Monitoring Issues

### Problem: Monitoring script not running

**Symptoms**:
- Log file empty or not updating
- No entries for several minutes

**Diagnosis**:
```bash
# Check cron job
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo crontab -l | grep monitor'

# Check script exists and is executable
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'ls -la /usr/local/bin/monitor_backends.sh'

# Check log file
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'ls -la /var/log/backend_health.log'
```

**Solutions**:
1. **Reconfigure monitoring**:
```bash
   ansible-playbook playbooks/configure-lb.yml -i inventory/hosts.ini --tags monitoring
```

2. **Run script manually to test**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo /usr/local/bin/monitor_backends.sh'
```

3. **Check cron service**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo systemctl status crond'
```

---

### Problem: Monitoring showing all backends DOWN when they're UP

**Diagnosis**:
```bash
# Test health endpoints manually from LB
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'curl -s http://10.0.1.224/health'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'curl -s http://10.0.2.83/health'
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'curl -s http://10.0.1.250/health'

# Check backend IPs in script
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'grep "BACKENDS=" /usr/local/bin/monitor_backends.sh -A5'
```

**Solutions**:
1. **Wrong backend IPs in script** - Update group_vars/all.yml and reconfigure
2. **Health endpoint not configured** - Run backend playbook:
```bash
   ansible-playbook playbooks/configure-backends.yml -i inventory/hosts.ini
```
3. **Network connectivity** - Check security groups allow LB → backend on port 80

---

## 5. Ansible Issues

### Problem: Variables undefined errors

**Symptoms**:
```
'web_root' is undefined
'project_name' is undefined
```

**Diagnosis**:
```bash
# Check group_vars
cat group_vars/all.yml

# Test variable loading
ansible-inventory --list -i inventory/hosts.ini | grep web_root
```

**Solutions**:
1. **Add defaults to roles**:
```bash
   # Each role should have defaults/main.yml
   cat roles/backend_nginx/defaults/main.yml
```

2. **Add vars to playbook**:
```yaml
   vars:
     web_root: "/usr/share/nginx/html"
     project_name: "ha-webapp"
```

3. **Ensure group_vars/all.yml is in correct location**:
```bash
   ls -la ansible/group_vars/all.yml
```

---

### Problem: Connection refused / timeout to EC2 instances

**Symptoms**:
```
UNREACHABLE! => {"changed": false, "msg": "Failed to connect to the host via ssh"}
```

**Diagnosis**:
```bash
# Test SSH manually
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'echo OK'

# Check security groups allow SSH from your IP
```

**Solutions**:
1. **Update security group** - Allow port 22 from your IP
2. **Check key permissions**:
```bash
   chmod 600 ~/.ssh/ha-webapp-key.pem
```
3. **Verify IPs in inventory**:
```bash
   cat inventory/hosts.ini
```

---

### Problem: DNF/YUM package conflicts (curl-minimal)

**Symptoms**:
```
package curl-minimal conflicts with curl
```

**Solution**:
Already fixed in playbooks with:
```yaml
- name: Remove curl-minimal
  dnf:
    name: curl-minimal
    state: absent
  ignore_errors: yes

- name: Install packages
  dnf:
    name: nginx
    state: present
    allowerasing: yes
```

If still occurring:
```bash
ansible all -i inventory/hosts.ini -m shell -a "sudo dnf remove -y curl-minimal" --become
```

---

## 6. Backend Server Issues

### Problem: Nginx not starting on backend

**Diagnosis**:
```bash
# Check status
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo systemctl status nginx'

# Check error log
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo tail -50 /var/log/nginx/error.log'

# Test configuration
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo nginx -t'
```

**Solutions**:
1. **Configuration syntax error** - Fix and reload:
```bash
   ansible-playbook playbooks/configure-backends.yml -i inventory/hosts.ini
```

2. **Port already in use**:
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo netstat -tlnp | grep :80'
```

3. **SELinux blocking** (if enabled):
```bash
   ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo setenforce 0'
```

---

### Problem: Health endpoint returning 404

**Diagnosis**:
```bash
# Test locally on backend
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'curl -I http://localhost/health'

# Check Nginx config
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo grep -A3 "location.*health" /etc/nginx/nginx.conf'
```

**Solution**:
Reconfigure backend:
```bash
ansible-playbook playbooks/configure-backends.yml -i inventory/hosts.ini
```

---

## 7. Network/Security Group Issues

### Problem: Load balancer can't reach backends

**Diagnosis**:
```bash
# Test from LB
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'curl -I http://10.0.1.224/'

# Check connectivity
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'ping -c 3 10.0.1.224'
```

**Solutions**:
1. **Check security groups**:
   - Backend SG must allow port 80 from LB security group
   - Not from LB IP, from LB *security group*

2. **Verify private IPs**:
```bash
   ansible web -i inventory/hosts.ini -m shell -a "hostname -I"
```

3. **Check route tables** - Ensure backends can communicate within VPC

---

## 8. Quick Diagnostic Commands

### Full System Health Check
```bash
#!/bin/bash
echo "=== SYSTEM HEALTH CHECK ==="
echo ""

echo "1. All services status:"
ansible all -i inventory/hosts.ini -m shell -a "sudo systemctl status nginx | grep Active" --become

echo ""
echo "2. Load balancer upstream config:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo grep -A10 "upstream backend" /etc/nginx/nginx.conf'

echo ""
echo "3. Recent access log:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -5 /var/log/nginx/access.log'

echo ""
echo "4. Health check log:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -10 /var/log/backend_health.log'

echo ""
echo "5. SSL certificate status:"
echo | openssl s_client -connect $LB_IP:443 2>/dev/null | openssl x509 -noout -dates

echo ""
echo "6. Cache directory:"
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo ls -la /var/cache/nginx/ 2>/dev/null | head -10'
```

---

## Need More Help?

### Check Logs
```bash
# Backend Nginx error log
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$WEB1_IP 'sudo tail -100 /var/log/nginx/error.log'

# LB Nginx error log
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo tail -100 /var/log/nginx/error.log'

# System logs
ssh -i ~/.ssh/ha-webapp-key.pem ec2-user@$LB_IP 'sudo journalctl -u nginx -n 50'
```

### Reconfigure Everything
```bash
# Full reconfiguration
ansible-playbook playbooks/configure-backends.yml -i inventory/hosts.ini
ansible-playbook playbooks/configure-lb.yml -i inventory/hosts.ini
```

### Verify Terraform State
```bash
cd terraform
terraform show | grep -E "public_ip|private_ip"
```