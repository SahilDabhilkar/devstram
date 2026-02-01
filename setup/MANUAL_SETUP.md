# Manual Setup Guide for HTB Machine "Pipeline"

This guide provides step-by-step instructions for manually setting up the machine
if the automated scripts fail or if you prefer manual configuration.

## Prerequisites

- Ubuntu 22.04 LTS (fresh installation recommended)
- Minimum 4GB RAM, 2 CPU cores, 50GB disk space
- Root access
- Internet connection

## Step 1: Update System

```bash
sudo apt-get update
sudo apt-get upgrade -y
```

## Step 2: Install Docker

```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo systemctl enable docker
sudo systemctl start docker

# Verify installation
docker --version
```

## Step 3: Install Docker Compose

```bash
# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.24.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify installation
docker-compose --version
```

## Step 4: Install Kubernetes Tools

```bash
# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Verify installations
kubectl version --client
minikube version
```

## Step 5: Install HashiCorp Vault

```bash
# Add HashiCorp repository
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list

# Install Vault
sudo apt-get update
sudo apt-get install vault -y

# Verify installation
vault version
```

## Step 6: Create System Users

```bash
# Create developer user
sudo useradd -m -s /bin/bash developer
echo "developer:devP@ss123" | sudo chpasswd

# Create gitlab-runner user
sudo useradd -m -s /bin/bash gitlab-runner
sudo usermod -aG docker gitlab-runner

# Create necessary directories
sudo mkdir -p /home/developer/.local
sudo chown -R developer:developer /home/developer
sudo chmod 700 /home/developer/.local
```

## Step 7: Clone Machine Files

```bash
# Clone the repository (or copy files manually)
cd /opt
sudo git clone <repository-url> pipeline
cd pipeline
```

## Step 8: Configure Network

```bash
# Set your static IP
export MACHINE_IP="10.10.11.XXX"  # Replace with your IP

# Update /etc/hosts
cat << EOF | sudo tee -a /etc/hosts
$MACHINE_IP gitlab.pipeline.htb
$MACHINE_IP registry.pipeline.htb
$MACHINE_IP vault.pipeline.htb
$MACHINE_IP kubernetes.pipeline.htb
$MACHINE_IP minio.pipeline.htb
EOF
```

## Step 9: Start Services

```bash
cd /opt/pipeline

# Create configuration directories
sudo mkdir -p config/{registry-auth,vault}

# Create registry authentication file
echo 'gitlab-ci:$2y$05$XqPJB9z8VdKXRzMNzY6JNOCl4rBDGxB8bL5cZ7KQnZYKtP9m8F2G6' | sudo tee config/registry-auth/htpasswd

# Start all services
sudo docker-compose up -d

# Check status
sudo docker-compose ps
```

## Step 10: Configure GitLab

```bash
# Wait for GitLab to start (this can take 5-10 minutes)
echo "Waiting for GitLab to start..."
while ! curl -s http://localhost/users/sign_in > /dev/null; do
    sleep 10
    echo "Still waiting..."
done

echo "GitLab is ready!"
```

Access GitLab at http://YOUR_IP and login:
- Username: root
- Password: GitL@bAdmin2024!

Create a new public project named "webapp" and add:
1. The vulnerable application code (webapp.py)
2. The .gitlab-ci.yml file
3. Dockerfile
4. requirements.txt

## Step 11: Start Minikube (Optional for full K8s simulation)

```bash
# Start minikube with docker driver
minikube start --driver=docker --memory=2048 --cpus=2

# Enable addons
minikube addons enable metrics-server
minikube addons enable dashboard

# Apply the vulnerable Kubernetes deployment
kubectl apply -f vulnerable-apps/k8s-deployment.yaml

# Check status
kubectl get pods -A
```

## Step 12: Configure Vault

```bash
# Set Vault address
export VAULT_ADDR='http://localhost:8200'

# Login with dev root token
export VAULT_TOKEN='dev-root-token-do-not-use-in-prod'
vault login $VAULT_TOKEN

# Enable KV secrets engine
vault secrets enable -version=2 -path=secret kv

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
    flag='HTB{v4ult_t0k3n_fr0m_k8s_s3cr3t_1s_g4m3_0v3r_r00t}'

# Verify secrets
vault kv list secret/
```

## Step 13: Create Flags

```bash
# User flag
echo 'HTB{pr0m3th3us_l34k5_4ll_th3_s3cr3ts_d3v0ps}' | sudo tee /home/developer/.local/user.txt
sudo chown developer:developer /home/developer/.local/user.txt
sudo chmod 400 /home/developer/.local/user.txt

# Root flag is in Vault (already created above)
```

## Step 14: Verify Setup

```bash
# Check all services are running
sudo docker-compose ps

# All should show "Up" status:
# - gitlab
# - registry
# - vault
# - minio
# - redis

# Test Prometheus
curl http://localhost:9090/api/v1/targets

# Test Registry (should require auth)
curl http://localhost:5000/v2/_catalog

# Test Vault
curl http://localhost:8200/v1/sys/health
```

## Step 15: Firewall Configuration (Optional)

```bash
# If using UFW
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 5000/tcp
sudo ufw allow 8200/tcp
sudo ufw allow 9090/tcp
sudo ufw enable
```

## Step 16: Final Checklist

- [ ] GitLab is accessible and configured
- [ ] Docker Registry requires authentication
- [ ] Vault is running and has secrets
- [ ] Prometheus is exposing metrics
- [ ] User flag exists in /home/developer/.local/user.txt
- [ ] Root flag is in Vault at secret/root/flag
- [ ] .gitlab-ci.yml contains hardcoded credentials
- [ ] Kubernetes deployment has misconfigurations

## Troubleshooting

### GitLab not starting
- Check logs: `sudo docker-compose logs gitlab`
- Increase memory allocation
- Wait longer (GitLab can take 10+ minutes on first start)

### Services can't communicate
- Check docker network: `docker network ls`
- Verify /etc/hosts entries
- Check firewall rules

### Vault not accessible
- Check if container is running: `docker ps | grep vault`
- Check logs: `docker logs pipeline-vault`
- Verify port 8200 is not blocked

## Maintenance

### Stop all services
```bash
cd /opt/pipeline
sudo docker-compose down
```

### Restart all services
```bash
cd /opt/pipeline
sudo docker-compose restart
```

### Reset to initial state
```bash
cd /opt/pipeline
sudo bash setup/reset.sh
```

## Security Notes

This machine is intentionally vulnerable for educational purposes.
**DO NOT** use these configurations in production environments.

All credentials are intentionally weak and exposed for CTF purposes.
