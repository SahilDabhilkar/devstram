#!/bin/bash

################################################################################
# HTB Machine "Pipeline" - Automated Installation Script
# This script sets up a complete DevSecOps vulnerable environment
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  HTB Machine: Pipeline - DevSecOps Environment Setup      ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}[!] This script must be run as root${NC}" 
   exit 1
fi

echo -e "${YELLOW}[*] Starting installation...${NC}"
echo ""

# Update system
echo -e "${YELLOW}[1/10] Updating system packages...${NC}"
apt-get update -qq
apt-get upgrade -y -qq

# Install prerequisites
echo -e "${YELLOW}[2/10] Installing prerequisites...${NC}"
apt-get install -y -qq \
    curl \
    wget \
    git \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    software-properties-common \
    jq \
    unzip \
    net-tools

# Install Docker
echo -e "${YELLOW}[3/10] Installing Docker...${NC}"
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    systemctl enable docker
    systemctl start docker
else
    echo -e "${GREEN}    Docker already installed${NC}"
fi

# Install Docker Compose
echo -e "${YELLOW}[4/10] Installing Docker Compose...${NC}"
if ! command -v docker-compose &> /dev/null; then
    curl -L "https://github.com/docker/compose/releases/download/v2.24.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
else
    echo -e "${GREEN}    Docker Compose already installed${NC}"
fi

# Install kubectl
echo -e "${YELLOW}[5/10] Installing kubectl...${NC}"
if ! command -v kubectl &> /dev/null; then
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm kubectl
else
    echo -e "${GREEN}    kubectl already installed${NC}"
fi

# Install minikube (lightweight K8s)
echo -e "${YELLOW}[6/10] Installing Minikube...${NC}"
if ! command -v minikube &> /dev/null; then
    curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
    install minikube-linux-amd64 /usr/local/bin/minikube
    rm minikube-linux-amd64
else
    echo -e "${GREEN}    Minikube already installed${NC}"
fi

# Install Vault
echo -e "${YELLOW}[7/10] Installing HashiCorp Vault...${NC}"
if ! command -v vault &> /dev/null; then
    wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/hashicorp.list
    apt-get update -qq
    apt-get install -y -qq vault
else
    echo -e "${GREEN}    Vault already installed${NC}"
fi

# Create users
echo -e "${YELLOW}[8/10] Creating system users...${NC}"
if ! id "developer" &>/dev/null; then
    useradd -m -s /bin/bash developer
    echo "developer:devP@ss123" | chpasswd
    echo -e "${GREEN}    Created user: developer${NC}"
fi

if ! id "gitlab-runner" &>/dev/null; then
    useradd -m -s /bin/bash gitlab-runner
    usermod -aG docker gitlab-runner
    echo -e "${GREEN}    Created user: gitlab-runner${NC}"
fi

# Setup directories
echo -e "${YELLOW}[9/10] Setting up directories...${NC}"
mkdir -p /opt/pipeline/{gitlab,registry,vault,kubernetes,monitoring}
mkdir -p /home/developer/.local
mkdir -p /var/log/pipeline

# Set permissions
chown -R developer:developer /home/developer
chmod 700 /home/developer/.local

# Install GitLab (using Docker for easier setup)
echo -e "${YELLOW}[10/10] Setting up services (this may take a while)...${NC}"

# We'll use docker-compose to orchestrate services
cd /opt/pipeline

echo -e "${GREEN}[✓] Installation complete!${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "  1. Run: sudo bash setup/configure-services.sh"
echo "  2. Run: sudo bash setup/configure-network.sh <YOUR_IP>"
echo "  3. Run: sudo bash setup/deploy-vulnerable-apps.sh"
echo ""
echo -e "${GREEN}Installation finished at: $(date)${NC}"
