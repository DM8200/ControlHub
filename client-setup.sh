#!/bin/bash

echo "=== Installing overlayroot (Deep Freeze) ==="
sudo apt update
sudo apt install overlayroot -y

echo "=== Enable Deep Freeze ==="
echo 'overlayroot="tmpfs"' | sudo tee /etc/overlayroot.conf

echo "=== Locking Deep Freeze config ==="
sudo chattr +i /etc/overlayroot.conf

echo "=== Disabling auto-updates ==="
sudo systemctl disable --now unattended-upgrades

echo "=== Creating local version file ==="
echo "version_1" | sudo tee /etc/client_image_version.txt

echo "=== Creating sync script ==="
sudo bash -c 'cat <<EOF > /usr/local/bin/sync-server.sh
#!/bin/bash
SERVER_IP="192.172.1.1"
SERVER_VERSION_URL="http://192.172.1.1/scripts/master_image_version.txt"
LOCAL_VERSION_FILE="/etc/client_image_version.txt"

curl -s --connect-timeout 5 \$SERVER_VERSION_URL -o /tmp/server_version.txt

if ! cmp -s /tmp/server_version.txt \$LOCAL_VERSION_FILE; then
    echo "New version found. Updating client."
    cp /tmp/server_version.txt \$LOCAL_VERSION_FILE
    reboot
fi
EOF'

sudo chmod +x /usr/local/bin/sync-server.sh

echo "=== Adding cron job for every 15 minutes check ==="
(crontab -l ; echo "*/15 * * * * /usr/local/bin/sync-server.sh") | crontab -

echo "=== Creating Student user (without sudo) ==="
sudo adduser --disabled-password --gecos "" student
sudo deluser student sudo

echo "=== Client setup complete ==="
echo "Reboot system now."
