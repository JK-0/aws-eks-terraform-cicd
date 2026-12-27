#!/bin/bash
# Log file
LOG_FILE="/var/log/setup_script.log"
exec > >(tee -a $LOG_FILE) 2>&1

# Update and install prerequisites
sudo apt-get update -y
sudo apt-get install -y curl unzip

# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Install Nginx, Docker, and other packages
sudo apt-get install -y nginx docker.io docker-compose certbot python3-certbot-nginx
sudo service docker start
sudo service nginx start
sudo usermod -aG docker ubuntu
sudo newgrp docker
sudo systemctl reload nginx


# Install Datadog Agent with the API Key
DD_API_KEY="${datadog_api_key}" \
DD_SITE="datadoghq.com" \
DD_APM_INSTRUMENTATION_ENABLED=host \
DD_ENV=prod \
bash -c "$(curl -L https://install.datadoghq.com/scripts/install_script_agent7.sh)"

# Step 5: Append configuration to the Datadog Agent configuration file
echo "Appending configuration to Datadog Agent..."
sudo tee -a /etc/datadog-agent/datadog.yaml > /dev/null <<EOL
logs_enabled: true
api_key: ${datadog_api_key}
site: datadoghq.com
hostname: ${datadog_host_name}
process_config:
  process_collection:
    enabled: true

# Enable Docker and Nginx log collection
listeners:
  - name: docker
config_providers:
  - name: docker
    polling: true
logs_config:
  container_collect_all: true
EOL


# Step 6: Add Datadog user to Docker group
echo "Adding Datadog user to Docker group..."
sudo usermod -aG docker dd-agent

# Step 7: Enable Nginx log collection
echo "Setting up Nginx log collection..."
sudo mkdir -p /etc/datadog-agent/conf.d/nginx.d/
sudo tee /etc/datadog-agent/conf.d/nginx.d/conf.yaml > /dev/null <<EOL
init_config:

instances:
  - host: 'localhost'
    port: 80
    logs:
      - type: file
        path: /var/log/nginx/access.log
        service: ${datadog_nginx_tag}
        source: nginx
        sourcecategory: http_access
        tags: 
          - env:production
      - type: file
        path: /var/log/nginx/error.log
        service: ${datadog_nginx_tag}
        source: nginx
        sourcecategory: http_error
        tags: 
          - env:production
EOL

# Set permissions for Nginx logs
echo "Setting permissions for Nginx logs..."
sudo chown www-data:dd-agent /var/log/nginx/*.log
sudo chmod 640 /var/log/nginx/*.log

# Update Nginx logrotate configuration
echo "Updating logrotate configuration for Nginx logs..."
sudo tee /etc/logrotate.d/nginx > /dev/null <<EOL
/var/log/nginx/*.log {
    daily
    missingok
    rotate 14
    compress
    delaycompress
    notifempty
    create 640 www-data dd-agent
    sharedscripts
    postrotate
        systemctl reload nginx > /dev/null 2>/dev/null || true
    endscript
}
EOL

# Restart the Datadog agent to apply the new configuration
echo "Restarting Datadog Agent..."
sudo systemctl restart datadog-agent

echo "Setup completed successfully."
