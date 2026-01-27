## Network Architecture

### Subnet Design
**Public Subnets (10.0.1.0/24, 10.0.2.0/24):**
- Load Balancer (lb-1)
- Backend Web Servers (web-1, web-2, web-3)
- Associated with route table containing default route to Internet Gateway
- Enables direct SSH access and package installation via internet

**Private Subnets (10.0.11.0/24, 10.0.12.0/24):**
- Reserved for future use (databases, internal services)
- No internet gateway route (internal only)

### Backend Server Placement Rationale
Backend servers are deployed in **public subnets** following the project requirement option: *"document limitations (backend updates via Ansible happen through public SSH)"*

**Why Public Subnets:**
1. Enable direct SSH access from administrator IP for Ansible configuration
2. Allow package installation from internet repositories (nginx, system updates)
3. Avoid additional infrastructure costs (NAT Gateway ~$32/month)
4. Simplify operational management and troubleshooting

**Security Maintained Through:**
- Security groups restrict HTTP access to Load Balancer only (SG-to-SG rule)
- Security groups restrict SSH access to admin IP only (CIDR rule: 20.192.21.51/32)
- No public HTTP/HTTPS access to backends - all application traffic via Load Balancer
- Proper network segmentation across multiple Availability Zones

### Traffic Flow
```
External Users
    ↓ (HTTP/HTTPS)
Load Balancer (Public Subnet)
    ↓ (HTTP - Port 80, SG-restricted)
Backend Servers (Public Subnet, SG-protected)

Administrator
    ↓ (SSH - Port 22, IP-restricted)
Backend Servers (Public Subnet, SG-protected)
```

This architecture ensures application security while maintaining operational flexibility for configuration management.