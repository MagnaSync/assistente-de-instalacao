echo "Gostaria de baixar o java? [s/n]"

read get
if [ "$get" = "s" ]; then
  cd
  sudo apt update
  sudo apt upgrade -y
  sudo apt install openjdk-25-jdk -y
  git clone https://github.com/MagnaSync/monitoramento-java-rede
  cd monitoramento-java-rede/ScriptJavaMagnaSync
  sudo apt update
  sudo apt install maven -y
  mvn clean package

  # Comando para rodar o JAVA
  #java -jar target/ScriptJavaMagnaSync-1.0-SNAPSHOT.jar
fi


echo "Gostaria de baixar o Python? [s/n]"

read get
if [ "$get" = "s" ]; then
  cd
  sudo apt update
  sudo apt upgrade -y
  sudo apt install python3 -y
  sudo apt install python3-pip -y
  sudo apt install python3-venv -y
  sudo apt install python3-venv python3-full -y
  git clone https://github.com/MagnaSync/monitoramento-python-hardware
  cd monitoramento-python-hardware
  python3 -m venv venv

  # Instalar dependências dentro da venv
  ./venv/bin/pip install --upgrade pip
  ./venv/bin/pip install -r requirements.txt

  # Comando para ativar a venv e rodar o script python
  # source venv/bin/activate
  # python3 script-captura-magnaSync.py
  
  # Comando para desativar a venv
  # deactivate 
fi