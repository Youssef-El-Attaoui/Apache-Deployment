# 🌐 Apache Web Server Deployment

A Bash script that fully automates the deployment of a hardened Apache2 web server on a Linux VM (Ubuntu/Debian), including SSL, virtual host configuration, security hardening, and firewall rules.

## What it does

| Step | Action |
|------|--------|
| 1 | Install Apache2, OpenSSL, UFW |
| 2 | Create webroot & sample index page |
| 3 | Generate self-signed SSL certificate (RSA 2048, 365 days) |
| 4 | Configure virtual host with HTTP → HTTPS redirect |
| 5 | Enable modules: ssl, rewrite, headers |
| 6 | Security hardening (hide version, disable directory listing) |
| 7 | UFW firewall: allow SSH(22), HTTP(80), HTTPS(443) |
| 8 | Restart & health check |

## Tech Stack

![Bash](https://img.shields.io/badge/Bash-5.0+-green)
![Apache](https://img.shields.io/badge/Apache-2.4-red)
![OpenSSL](https://img.shields.io/badge/OpenSSL-3.0-blue)
![UFW](https://img.shields.io/badge/Firewall-UFW-orange)
![Linux](https://img.shields.io/badge/Linux-Ubuntu%2FDebian-orange)

## Usage

```bash
git clone https://github.com/Youssef-El-Attaoui/apache-deployment.git
cd apache-deployment
chmod +x deploy.sh

# Demo / dry run (works on Windows too)
./deploy.sh --dry-run

# Real deployment (Linux VM only, requires root)
sudo ./deploy.sh
```

## Security Features

- **SSL/TLS** — Self-signed certificate, TLS 1.2+ only, modern cipher suites
- **Security headers** — HSTS, X-Frame-Options, X-XSS-Protection, CSP
- **HTTP → HTTPS** — Automatic redirect (301)
- **Server hardening** — Version hidden (`ServerTokens Prod`), TRACE disabled
- **Directory listing** — Disabled globally
- **UFW firewall** — Default deny, only 22/80/443 open

## Virtual Host Config

```apache
<VirtualHost *:443>
    SSLProtocol all -SSLv3 -TLSv1 -TLSv1.1
    Header always set Strict-Transport-Security "max-age=63072000"
    Header always set X-Frame-Options "SAMEORIGIN"
    Options -Indexes +FollowSymLinks
</VirtualHost>
```

## Project Structure

```
apache-deployment/
├── deploy.sh        # Main deployment script
└── README.md
```

---

**Author:** Youssef El Attaoui — Master Cybersecurity, Cloud & Networks @ Éstiam Paris
