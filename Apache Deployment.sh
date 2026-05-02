#!/bin/bash
# ─────────────────────────────────────────────────────────────────
#  Apache Web Server Deployment - Youssef El Attaoui
#  Master Cybersecurity, Cloud & Networks - Éstiam Paris
#
#  Automates the full deployment of a hardened Apache web server
#  on a Linux VM (Ubuntu/Debian):
#  - Installation & configuration
#  - Virtual hosts setup
#  - SSL self-signed certificate
#  - Security hardening
#  - Firewall rules (UFW)
#  - Automated health check
# ─────────────────────────────────────────────────────────────────

# ──────────── CONFIG ────────────
DOMAIN="youssef-lab.local"
WEBROOT="/var/www/$DOMAIN"
APACHE_CONF="/etc/apache2/sites-available/$DOMAIN.conf"
SSL_DIR="/etc/apache2/ssl"
LOG_FILE="/var/log/apache_deploy.log"
ADMIN_EMAIL="admin@$DOMAIN"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ──────────── HELPERS ────────────
log() { echo -e "$(date '+%Y-%m-%d %H:%M:%S') | $1" | tee -a "$LOG_FILE"; }
success() { echo -e "${GREEN}[✓] $1${NC}"; log "[SUCCESS] $1"; }
info()    { echo -e "${BLUE}[*] $1${NC}";  log "[INFO] $1"; }
warn()    { echo -e "${YELLOW}[!] $1${NC}"; log "[WARN] $1"; }
error()   { echo -e "${RED}[✗] $1${NC}";  log "[ERROR] $1"; exit 1; }

check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root. Use: sudo $0"
    fi
}

# ──────────── BANNER ────────────
banner() {
    echo -e "${CYAN}"
    echo "  ╔══════════════════════════════════════════════════════╗"
    echo "  ║     APACHE DEPLOYMENT - Youssef El Attaoui           ║"
    echo "  ║     Master Cybersecurity, Cloud & Networks            ║"
    echo "  ╚══════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo -e "  Domain  : ${YELLOW}$DOMAIN${NC}"
    echo -e "  Webroot : ${YELLOW}$WEBROOT${NC}"
    echo -e "  Log     : ${YELLOW}$LOG_FILE${NC}\n"
}

# ──────────── STEP 1 : INSTALL ────────────
install_apache() {
    info "Step 1/7 — Installing Apache2..."
    apt-get update -qq >> "$LOG_FILE" 2>&1
    apt-get install -y apache2 openssl ufw >> "$LOG_FILE" 2>&1 || error "Failed to install packages"
    systemctl enable apache2 >> "$LOG_FILE" 2>&1
    systemctl start apache2
    success "Apache2 installed and started"
}

# ──────────── STEP 2 : WEBROOT ────────────
setup_webroot() {
    info "Step 2/7 — Setting up webroot..."
    mkdir -p "$WEBROOT"/{html,logs,ssl}

    # Create sample index page
    cat > "$WEBROOT/html/index.html" << EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>$DOMAIN - Lab Server</title>
    <style>
        body { font-family: 'Segoe UI', sans-serif; background: #0d1117; color: #c9d1d9;
               display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; }
        .card { background: #161b22; border: 1px solid #30363d; border-radius: 12px;
                padding: 40px 60px; text-align: center; max-width: 600px; }
        h1 { color: #58a6ff; font-size: 2em; }
        .badge { background: #238636; color: white; padding: 4px 12px;
                 border-radius: 20px; font-size: 14px; display: inline-block; margin: 10px 0; }
        p { color: #8b949e; margin: 10px 0; }
        .tech { display: flex; gap: 10px; justify-content: center; flex-wrap: wrap; margin-top: 20px; }
        .tag { background: #21262d; border: 1px solid #30363d; padding: 4px 10px; border-radius: 6px; font-size: 13px; }
    </style>
</head>
<body>
    <div class="card">
        <h1>🚀 $DOMAIN</h1>
        <div class="badge">✅ Server Online</div>
        <p>Apache Web Server deployed and secured</p>
        <p>Author: Youssef El Attaoui</p>
        <p>Master Cybersecurity, Cloud & Networks @ Éstiam Paris</p>
        <div class="tech">
            <span class="tag">Apache 2</span>
            <span class="tag">SSL/TLS</span>
            <span class="tag">UFW</span>
            <span class="tag">Ubuntu</span>
            <span class="tag">Virtual Host</span>
        </div>
    </div>
</body>
</html>
EOF

    chown -R www-data:www-data "$WEBROOT"
    chmod -R 755 "$WEBROOT"
    success "Webroot created: $WEBROOT"
}

# ──────────── STEP 3 : SSL ────────────
generate_ssl() {
    info "Step 3/7 — Generating self-signed SSL certificate..."
    mkdir -p "$SSL_DIR"

    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "$SSL_DIR/$DOMAIN.key" \
        -out "$SSL_DIR/$DOMAIN.crt" \
        -subj "/C=FR/ST=IDF/L=Paris/O=Lab/OU=IT/CN=$DOMAIN/emailAddress=$ADMIN_EMAIL" \
        >> "$LOG_FILE" 2>&1 || error "SSL certificate generation failed"

    chmod 600 "$SSL_DIR/$DOMAIN.key"
    chmod 644 "$SSL_DIR/$DOMAIN.crt"
    success "SSL certificate generated (365 days)"
}

# ──────────── STEP 4 : VIRTUAL HOST ────────────
configure_vhost() {
    info "Step 4/7 — Configuring virtual host..."

    cat > "$APACHE_CONF" << EOF
# Virtual Host - $DOMAIN
# Generated by deploy.sh - Youssef El Attaoui

<VirtualHost *:80>
    ServerName $DOMAIN
    ServerAdmin $ADMIN_EMAIL
    DocumentRoot $WEBROOT/html

    # Redirect HTTP to HTTPS
    RewriteEngine On
    RewriteRule ^(.*)$ https://%{HTTP_HOST}\$1 [R=301,L]

    ErrorLog $WEBROOT/logs/error.log
    CustomLog $WEBROOT/logs/access.log combined
</VirtualHost>

<VirtualHost *:443>
    ServerName $DOMAIN
    ServerAdmin $ADMIN_EMAIL
    DocumentRoot $WEBROOT/html

    # SSL Configuration
    SSLEngine on
    SSLCertificateFile    $SSL_DIR/$DOMAIN.crt
    SSLCertificateKeyFile $SSL_DIR/$DOMAIN.key

    # Modern SSL settings
    SSLProtocol all -SSLv3 -TLSv1 -TLSv1.1
    SSLCipherSuite ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256
    SSLHonorCipherOrder off

    # Security headers
    Header always set X-Content-Type-Options "nosniff"
    Header always set X-Frame-Options "SAMEORIGIN"
    Header always set X-XSS-Protection "1; mode=block"
    Header always set Strict-Transport-Security "max-age=63072000"
    Header always set Referrer-Policy "strict-origin-when-cross-origin"

    <Directory $WEBROOT/html>
        Options -Indexes +FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog $WEBROOT/logs/ssl_error.log
    CustomLog $WEBROOT/logs/ssl_access.log combined
</VirtualHost>
EOF

    success "Virtual host configured"
}

# ──────────── STEP 5 : ENABLE MODULES ────────────
enable_modules() {
    info "Step 5/7 — Enabling Apache modules..."
    a2enmod ssl rewrite headers >> "$LOG_FILE" 2>&1
    a2ensite "$DOMAIN" >> "$LOG_FILE" 2>&1
    a2dissite 000-default >> "$LOG_FILE" 2>&1
    success "Modules enabled: ssl, rewrite, headers"
}

# ──────────── STEP 6 : SECURITY HARDENING ────────────
harden_apache() {
    info "Step 6/7 — Hardening Apache configuration..."

    # Hide Apache version info
    cat >> /etc/apache2/conf-available/security.conf << EOF

# Security hardening - Youssef El Attaoui
ServerTokens Prod
ServerSignature Off
TraceEnable Off
EOF

    # Disable directory listing globally
    sed -i 's/Options Indexes FollowSymLinks/Options FollowSymLinks/' \
        /etc/apache2/apache2.conf 2>/dev/null

    success "Apache hardened: version hidden, directory listing disabled"
}

# ──────────── STEP 7 : FIREWALL ────────────
configure_firewall() {
    info "Step 7/7 — Configuring UFW firewall..."

    ufw --force reset >> "$LOG_FILE" 2>&1
    ufw default deny incoming >> "$LOG_FILE" 2>&1
    ufw default allow outgoing >> "$LOG_FILE" 2>&1
    ufw allow 22/tcp comment "SSH"    >> "$LOG_FILE" 2>&1
    ufw allow 80/tcp comment "HTTP"   >> "$LOG_FILE" 2>&1
    ufw allow 443/tcp comment "HTTPS" >> "$LOG_FILE" 2>&1
    ufw --force enable >> "$LOG_FILE" 2>&1

    success "UFW configured: SSH(22), HTTP(80), HTTPS(443) allowed"
}

# ──────────── RESTART & TEST ────────────
restart_and_test() {
    info "Restarting Apache and running health check..."

    apache2ctl configtest >> "$LOG_FILE" 2>&1 || error "Apache config test failed"
    systemctl restart apache2

    sleep 2

    if systemctl is-active --quiet apache2; then
        success "Apache is running ✅"
    else
        error "Apache failed to start"
    fi

    # Test HTTP response
    if command -v curl &>/dev/null; then
        HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" "https://$DOMAIN" 2>/dev/null)
        if [[ "$HTTP_CODE" == "200" ]]; then
            success "Health check passed — HTTP $HTTP_CODE"
        else
            warn "Health check returned HTTP $HTTP_CODE (may need /etc/hosts entry)"
        fi
    fi
}

# ──────────── SUMMARY ────────────
summary() {
    echo ""
    echo -e "${GREEN}╔══════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║              DEPLOYMENT COMPLETE ✅                  ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  🌐 HTTP  : ${CYAN}http://$DOMAIN${NC}  (→ redirects to HTTPS)"
    echo -e "  🔒 HTTPS : ${CYAN}https://$DOMAIN${NC}"
    echo -e "  📁 Root  : ${YELLOW}$WEBROOT/html${NC}"
    echo -e "  📋 Logs  : ${YELLOW}$WEBROOT/logs/${NC}"
    echo -e "  🔑 SSL   : ${YELLOW}$SSL_DIR/${NC}"
    echo ""
    echo -e "  Add to /etc/hosts: ${YELLOW}127.0.0.1 $DOMAIN${NC}"
    echo ""
    log "Deployment completed successfully"
}

# ──────────── MAIN ────────────
main() {
    check_root
    banner
    install_apache
    setup_webroot
    generate_ssl
    configure_vhost
    enable_modules
    harden_apache
    configure_firewall
    restart_and_test
    summary
}

# ──────────── DRY RUN MODE (for demo on Windows) ────────────
if [[ "$1" == "--dry-run" ]]; then
    banner
    echo -e "${YELLOW}[DRY RUN MODE] - Steps that would be executed:${NC}\n"
    echo "  1. apt-get install apache2 openssl ufw"
    echo "  2. Create webroot: $WEBROOT"
    echo "  3. Generate SSL certificate (self-signed, 365 days)"
    echo "  4. Configure virtual host with HTTP→HTTPS redirect"
    echo "  5. Enable modules: ssl, rewrite, headers"
    echo "  6. Harden: hide server version, disable directory listing"
    echo "  7. UFW firewall: allow 22, 80, 443 | deny all else"
    echo "  8. Restart Apache & health check"
    echo ""
    echo -e "${GREEN}Run with sudo on a Linux VM to deploy for real.${NC}"
    exit 0
fi

main
