#!/bin/bash

PROJETO="aplicao-web-api-WebDataViz"
SUBPASTA="web-data-viz"
DISCO="/dev/nvme1n1"
MAC_ADDRESS="0a:ff:e4:e8:6c:e5"

# Atualizar o sistema
echo "Gostaria de atualizar o SO? [s/n]"
read get
if [ "$get" = "s" ]; then
  sudo apt update -y
  sudo apt upgrade -y
fi

# Instalar o Docker
echo "Gostaria de instalar o Docker? [s/n]"
read get
if [ "$get" = "s" ]; then
  sudo apt install docker.io git -y
  sudo systemctl start docker
  sudo systemctl enable docker
  docker --version
  sudo docker network create minha-rede
fi

# Container do banco MySQL
echo "Gostaria de criar o container do banco MySQL? [s/n]"
read get
if [ "$get" = "s" ]; then
  sudo mkdir -p /dados/mysql
  
  read -s -p "Senha do root do MySQL: " SENHA_ROOT
  echo
  
  read -s -p "Senha do usuario aluno2: " SENHA_ALUNO
  echo

  sudo docker pull mysql:8
  sudo docker rm -f magnasync
  sudo docker run -d --name magnasync --restart unless-stopped \
    -p 3306:3306 \
    -v /dados/mysql:/var/lib/mysql \
    -e MYSQL_DATABASE=magnasync \
    -e MYSQL_ROOT_PASSWORD="$SENHA_ROOT" \
    -e MYSQL_USER=aluno2 \
    -e MYSQL_PASSWORD="$SENHA_ALUNO" \
    mysql:8

  echo "Aguardando o MySQL iniciar..."
  sleep 10

  sudo docker ps -a
  sudo docker logs --tail 5 magnasync

  # Importar o script SQL (arquivo banco.sql na mesma pasta do script)
 echo "Gostaria de importar o banco.sql? [s/n]"
 read get
 if [ "$get" = "s" ]; then
  read -s -p "Senha do root do MySQL: " SENHA_ROOT
  echo
  git clone https://github.com/MagnaSync/database-mysql-schema
  sudo docker exec -i -e MYSQL_PWD="$SENHA_ROOT" magnasync mysql -uroot < database-mysql-schema/script-tabelas.sql
  sudo docker exec -i -e MYSQL_PWD="$SENHA_ROOT" magnasync mysql -uroot < database-mysql-schema/script-inserts-selects.sql
  sudo docker exec -e MYSQL_PWD="$SENHA_ROOT" magnasync mysql -uroot -e "USE magnasync; SHOW TABLES;"
 fi
 sudo docker network connect minha-rede magnasync
fi

#Instalando os scripts de captura

# JAVA
echo "Gostaria de instalar o Java? [s/n]"
read get

if [ "$get" = "s" ]; then

  sudo docker pull eclipse-temurin:25

  read -s -p "WEBHOOK: " SLACK_WEBHOOK_URL
  echo

  
sudo docker run -d \
  --name container-java \
  --network minha-rede \
  -e DB_HOST=magnasync \
  -e MAC_ADDRESS="$MAC_ADDRESS" \
  -e DB_PORT=3306 \
  -e DB_DATABASE=magnasync \
  -e DB_USER=aluno2 \
  -e DB_PASSWORD=sptech \
  -e SLACK_WEBHOOK_URL="$SLACK_WEBHOOK_URL" \
  eclipse-temurin:25 \
  bash -c "apt-get update && apt-get install -y git maven && git clone https://github.com/MagnaSync/monitoramento-java-rede.git && cd monitoramento-java-rede/ScriptJavaMagnaSync && mvn clean package && java -jar target/ScriptJavaMagnaSync-1.0-SNAPSHOT.jar"

fi

# PYTHON
echo "Gostaria de instalar o Python? [s/n]"
read get

if [ "$get" = "s" ]; then

  sudo docker pull python:3.14

  sudo docker run -it \
  --name container-python \
  --network minha-rede \
  -e DB_HOST=magnasync \
  -e MAC_ADDRESS="$MAC_ADDRESS" \
  -e DB_PORT=3306 \
  -e DB_DATABASE=magnasync \
  -e SLACK_WEBHOOK_URL="$SLACK_WEBHOOK_URL" \
  -e DB_USER=aluno2 \
  -e DB_PASSWORD=sptech \
  python:3.14 \
  bash -c "apt-get update && apt-get install -y git && git clone https://github.com/MagnaSync/monitoramento-python-hardware && cd monitoramento-python-hardware && pip install -r requirements.txt && python script-captura-magnaSync.py"

fi


# Disco EBS (rode esta parte só uma vez)
echo "Gostaria de preparar o disco EBS? [s/n]"
read get
if [ "$get" = "s" ]; then
  lsblk -e7
  sudo mkdir -p /dados
  sudo blkid $DISCO || sudo mkfs.ext4 $DISCO
  sudo mount $DISCO /dados
  sudo chown ubuntu:ubuntu /dados
  echo "UUID=$(sudo blkid -s UUID -o value $DISCO) /dados ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
fi


# Clonar o projeto
echo "Gostaria de clonar o projeto? [s/n]"
read get
if [ "$get" = "s" ]; then
  rm -rf "$PROJETO"
  git clone https://github.com/MagnaSync/aplicao-web-api-WebDataViz.git
fi

cd "$PROJETO/$SUBPASTA" || exit 1

# Criar o Dockerfile
cat << EOF > Dockerfile
FROM node:20-slim
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-pip python3-venv \\
    && rm -rf /var/lib/apt/lists/*
COPY . .
RUN npm install
RUN python3 -m venv /app/.venv && /app/.venv/bin/pip install --no-cache-dir -r scripts/requirements.txt
EXPOSE 3333
CMD ["sh", "-c", "/app/.venv/bin/python scripts/relatorio_cpu.py & /app/.venv/bin/python scripts/relatorio_visao_geral.py & exec npm start"]
EOF

# Criar a imagem e executar a API
sudo docker build -t aplicao-web-api-webdataviz-imagem:1.0 .

read -s -p "Senha do usuario aluno2: " SENHA_ALUNO
echo

read -p "Bot slack: " SLACK_BOT_TOKEN
echo

read -p "Canal slack: " SLACK_CHANNEL_ID
echo

sudo docker rm -f site
sudo docker run -d --name site --restart unless-stopped \
  --network minha-rede \
  -p 3333:3333 \
  -e DB_HOST=$(hostname -I | cut -d' ' -f1) \
  -e DB_PORT=3306 \
  -e DB_DATABASE=magnasync \
  -e DB_USER=aluno2 \
  -e DB_PASSWORD="$SENHA_ALUNO" \
  -e SLACK_BOT="$SLACK_BOT_TOKEN" \
  -e SLACK_BOT_TOKEN="$SLACK_BOT_TOKEN" \
  -e SLACK_CHANNEL="$SLACK_CHANNEL_ID" \
  -e SLACK_CHANNEL_ID="$SLACK_CHANNEL_ID" \
  -e SLACK_CHANNEL_VISAO_GERAL="$SLACK_CHANNEL_ID" \
  -e PYTHON_PATH=../../monitoramento-python-hardware/.venv/bin/python \
  -e RELATORIO_SCRIPT=../../monitoramento-python-hardware/relatorio-rede.py \
  aplicao-web-api-webdataviz-imagem:1.0

echo "API iniciada no Docker."
