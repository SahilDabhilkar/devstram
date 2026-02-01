#!/bin/bash
################################################################################
# HTB Machine "Pipeline" - Reset Script
# This script resets the machine to its initial vulnerable state
################################################################################

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${YELLOW}║       HTB Machine: Pipeline - Reset Script                ║${NC}"
echo -e "${YELLOW}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Confirm reset
read -p "This will reset the machine to initial state. Continue? (y/N): " confirm
if [[ ! $confirm =~ ^[Yy]$ ]]; then
    echo "Reset cancelled."
    exit 0
fi

echo -e "${YELLOW}[1/7] Stopping all services...${NC}"
cd /home/claude/htb-devsecops-machine
docker-compose down -v 2>/dev/null || true

echo -e "${YELLOW}[2/7] Cleaning Docker resources...${NC}"
docker system prune -af --volumes 2>/dev/null || true

echo -e "${YELLOW}[3/7] Stopping minikube...${NC}"
minikube delete 2>/dev/null || true

echo -e "${YELLOW}[4/7] Resetting user home directories...${NC}"
# Reset developer user
if id "developer" &>/dev/null; then
    rm -rf /home/developer/*
    rm -rf /home/developer/.*
    mkdir -p /home/developer/.local
    echo 'HTB{pr0m3th3us_l34k5_4ll_th3_s3cr3ts_d3v0ps}' > /home/developer/.local/user.txt
    chown -R developer:developer /home/developer
    chmod 700 /home/developer/.local
    chmod 400 /home/developer/.local/user.txt
fi

echo -e "${YELLOW}[5/7] Cleaning logs...${NC}"
rm -rf /var/log/pipeline/* 2>/dev/null || true
rm -rf /opt/pipeline/logs/* 2>/dev/null || true

echo -e "${YELLOW}[6/7] Recreating configuration...${NC}"
# Recreate registry auth
mkdir -p /home/claude/htb-devsecops-machine/config/registry-auth
echo 'gitlab-ci:$2y$05$XqPJB9z8VdKXRzMNzY6JNOCl4rBDGxB8bL5cZ7KQnZYKtP9m8F2G6' > /home/claude/htb-devsecops-machine/config/registry-auth/htpasswd

echo -e "${YELLOW}[7/7] Restarting services...${NC}"
cd /home/claude/htb-devsecops-machine
docker-compose up -d

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Machine reset complete!                                  ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Waiting for services to start...${NC}"
sleep 30

# Configure Vault again
echo -e "${YELLOW}Re-populating Vault secrets...${NC}"
export VAULT_ADDR='http://localhost:8200'
export VAULT_TOKEN='dev-root-token-do-not-use-in-prod'

# Wait for Vault
while ! curl -s http://localhost:8200/v1/sys/health > /dev/null; do
    sleep 5
done

vault secrets enable -version=2 -path=secret kv 2>/dev/null || true

vault kv put secret/database/credentials \
    username=dbadmin \
    password='DB@dminP@ss2024!' \
    host='postgres.pipeline.htb' 2>/dev/null

vault kv put secret/api/keys \
    gitlab_token='glpat-xxxxxxxxxxxxxxxxxxxx' \
    aws_access_key='AKIAIOSFODNN7EXAMPLE' \
    aws_secret_key='wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY' 2>/dev/null

vault kv put secret/root/flag \
    flag='HTB{v4ult_t0k3n_fr0m_k8s_s3cr3t_1s_g4m3_0v3r_r00t}' 2>/dev/null

echo ""
echo -e "${GREEN}[✓] Machine is ready!${NC}"
echo ""
echo "Services status:"
docker-compose ps
