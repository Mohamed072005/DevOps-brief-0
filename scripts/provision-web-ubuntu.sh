#!/bin/bash

set -e

echo ">>> Updating packages"
apt update -y

echo ">>> Installing required packages"
apt install -y nginx

echo ">>> Enabling nginx"
systemctl start nginx
systemctl enable nginx

echo ">>> Setup complete."
