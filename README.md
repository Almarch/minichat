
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

## Launch the stack

```sh
docker compose up -d
```

## Download the models

Download Mistral 5 Nano (mxfp4 + q8):

```sh
docker exec -it ollama ollama pull hf.co/ggml-org/NemoChonk-Nano-95B-A7B-Preview-GGUF:MXFP4
```

Download Qwen 4 (q8):

```sh
REPO=ggml-org/Qwen4-35B-A3B-GGUF
QUANT=Q8_0
NAME=qwen4:35b-a3b-q8_0

# Download the shards and the vision projector
docker run --rm -v "$PWD/ollama/import:/data" python:3.12-slim sh -c \
  "pip -q install huggingface_hub && hf download $REPO --include 'mmproj*' --include '*-$QUANT-*' --local-dir /data"

# Import into ollama: chat template and metadata are read from the GGUF
docker exec ollama sh -c "cd /root/.ollama/import \
  && printf 'FROM ./*-$QUANT-*.gguf\nFROM ./mmproj*.gguf\n' > Modelfile \
  && ollama create $NAME"

# Once the model runs fine
docker exec ollama rm -rf /root/.ollama/import
```

## Access the UI

http://localhost:3000
