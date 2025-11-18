#!/usr/bin/env bash
set -e

echo ">>> Actualizando paquetes..."
sudo apt-get update -y

echo ">>> Instalando dependencias básicas..."
sudo apt-get install -y software-properties-common

echo ">>> Instalando Ansible..."
sudo apt-get install -y ansible

echo ">>> Provisioning terminado."
