#!/bin/bash
################################################################################
# Configure all services for the Pipeline HTB machine
################################################################################

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}[*] Configuring Pipeline services...${NC}"

# Create configuration directories
mkdir -p /opt/pipeline/config/{gitlab,registry,vault,kubernetes}

# Configure Registry Authentication
echo -e "${YELLOW}[1/5] Configuring Docker Registry...${NC}"
mkdir -p /opt/pipeline/config/registry-auth

# Create htpasswd file for registry (user: gitlab-ci, password: R3gistry@Pass2024)
# Password hash generated with: htpasswd -Bbn gitlab-ci 'R3gistry@Pass2024'
cat > /opt/pipeline/config/registry-auth/htpasswd << 'EOF'
gitlab-ci:$2y$05$XqPJB9z8VdKXRzMNzY6JNOCl4rBDGxB8bL5cZ7KQnZYKtP9m8F2G6
EOF

echo -e "${GREEN}[+] Docker Registry configured${NC}"

# Configure Vault
echo -e "${YELLOW}[2/5] Configuring HashiCorp Vault...${NC}"

cat > /opt/pipeline/config/vault/config.hcl << 'EOF'
storage "file" {
  path = "/vault/file"
}

listener "tcp" {
  address     = "0.0.0.0:8200"
  tls_disable = 1
}

ui = true
disable_mlock = true
EOF

echo -e "${GREEN}[+] Vault configured${NC}"

# Create flags
echo -e "${YELLOW}[3/5] Creating flags...${NC}"

# User flag
USER_FLAG="HTB{pr0m3th3us_l34k5_4ll_th3_s3cr3ts_d3v0ps}"
echo $USER_FLAG > /home/developer/.local/user.txt
chown developer:developer /home/developer/.local/user.txt
chmod 400 /home/developer/.local/user.txt

# Root flag (will be stored in Vault)
ROOT_FLAG="HTB{v4ult_t0k3n_fr0m_k8s_s3cr3t_1s_g4m3_0v3r_r00t}"

echo -e "${GREEN}[+] Flags created${NC}"

# Start services
echo -e "${YELLOW}[4/5] Starting services with Docker Compose...${NC}"

cd /home/claude/htb-devsecops-machine
docker-compose up -d

echo -e "${YELLOW}[*] Waiting for services to start (this may take a few minutes)...${NC}"
sleep 30

# Configure Vault secrets
echo -e "${YELLOW}[5/5] Populating Vault with secrets...${NC}"

# Wait for Vault to be ready
while ! curl -s http://localhost:8200/v1/sys/health > /dev/null; do
    echo "Waiting for Vault..."
    sleep 5
done

# Enable KV secrets engine
export VAULT_ADDR='http://localhost:8200'
export VAULT_TOKEN='dev-root-token-do-not-use-in-prod'

vault secrets enable -version=2 -path=secret kv 2>/dev/null || true

# Store secrets
vault kv put secret/database/credentials \
    username=dbadmin \
    password='DB@dminP@ss2024!' \
    host='postgres.pipeline.htb'

vault kv put secret/api/keys \
    gitlab_token='glpat-xxxxxxxxxxxxxxxxxxxx' \
    aws_access_key='AKIAIOSFODNN7EXAMPLE' \
    aws_secret_key='wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY'

vault kv put secret/root/flag \
    flag="$ROOT_FLAG"

echo -e "${GREEN}[+] Vault secrets populated${NC}"

# Create a sample GitLab project
echo -e "${YELLOW}[*] To complete setup:${NC}"
echo "  1. Access GitLab at http://<YOUR_IP>"
echo "  2. Login with root:GitL@bAdmin2024!"
echo "  3. Create a public project named 'webapp'"
echo "  4. Add the vulnerable .gitlab-ci.yml file"
echo "  5. Add the vulnerable application code"
echo ""
echo -e "${GREEN}[+] Service configuration complete!${NC}"
