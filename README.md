
## Install nvidia container toolkit

```sh
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg \
&& curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
sed "s/\$(ARCH)/$(dpkg --print-architecture)/g" | \
sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt update
sudo apt install -y nvidia-container-toolkit

sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

## Generate ollama API key

```sh
echo "OPEN_TERMINAL_API_KEY=$(openssl rand -hex 32)" > .env
```

## Launch the stack and pull a model

```sh
docker compose up -d
docker ps
docker exec -it ollama ollama pull mistral-5-nano:95b-a7b-q4_K_M
docker exec -it ollama ollama pull qwen4:35b-a3b-q4_K_M
```

## Access the UI

http://localhost:3000
