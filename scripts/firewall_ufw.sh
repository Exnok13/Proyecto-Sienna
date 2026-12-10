#!/bin/bash
set -euo pipefail

sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp comment 'SSH restringido por IP en AWS Security Group'
sudo ufw allow 80/tcp comment 'HTTP para redireccion forzada a HTTPS'
sudo ufw allow 443/tcp comment 'HTTPS Gateway Nginx'
sudo ufw --force enable
sudo ufw status verbose
