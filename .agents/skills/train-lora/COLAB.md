# Google Colab Training Guide (`google-colab-cli`)

Use this guide when offloading LoRA training from the local GPU to Google Colab (e.g., L4 24GB or A100 40/80GB).

## 1. CLI Setup & Account Quota

- Install: `uv tool install google-colab-cli` (provides `colab`).
- Check balance & burn rate: `colab --auth=oauth2 usage`
- Switching Google accounts: OAuth tokens are cached in the OS keyring (`service="google-colab-cli"`, `username="oauth_token"`). Delete that keyring entry before re-running `colab --auth=oauth2 usage` to log into another account.

## 2. Provisioning & Environment Differences

- Create runtime: `colab new -s <name> --gpu L4` (22.5 GB usable VRAM, ~1.94 CU/hr) or `--gpu A100`.
- **No Docker in Colab**: Do **not** use `run.sh` or `train.sh`. Install dependencies directly in the Colab Python environment and set `PYTHONPATH=/content/sd-scripts`:
  ```bash
  pip install -r /content/requirements.docker.txt onnxruntime-gpu pillow
  ```
- **Model files**: Do **not** upload multi-GB base models from home. Download them directly on the Colab VM from Hugging Face (`huggingface_hub.hf_hub_download`), which only takes ~2–3 minutes for ~19 GB.
- **Code & Dataset**: Pack `sd-scripts/` (excluding `.git`), `dataset*/`, `requirements.docker.txt`, and the Colab `.toml` (with `/content/...` paths) into a `.tar.gz` and upload via `colab upload -s <name> bundle.tar.gz /content/bundle.tar.gz`.
- **Natural-language captioning** (for MOSS-Image): If captions are not prepared yet, run a lightweight VLM (e.g., `Qwen/Qwen2.5-VL-3B-Instruct`) on the Colab GPU first, then **restart the kernel** (`colab restart-kernel -s <name>`) before training so leftover VRAM is completely freed.

## 3. Google Drive Storage Convention

Mount Drive with `colab drivemount -s <name>` (requires one-time browser OAuth approval per session). Keep Drive tidy by placing all artifacts under a single dedicated hierarchy:

```text
/content/drive/MyDrive/lora-training/<model-family>/<output_name>/
├── logs/
├── sample/
└── <output_name>-000002.safetensors ...
```

## 4. Critical Anti-Timeout & Anti-Idle Rules

1. **`colab exec` 30s silent timeout**: `colab exec` defaults to `--timeout 30` and fails if the kernel produces no output for 30s (e.g., `pip install -q` or model loading). Always pass `--timeout 600` (or higher) for setup commands, and avoid `-q` on long installs.
2. **Colab Pro idle reclamation (~75 min)**: Colab Pro / Google AI Pro does **not** include headless 24h background execution. Running `nohup ... &` over `colab ssh` with no active foreground output will cause Colab to reclaim the VM after ~75 minutes as idle.
   - **Recommended pattern**: Start training in the background (`nohup accelerate launch ... > .../train.log 2>&1 &`) so brief connection drops cannot kill the process, **and** keep a foreground `colab exec --timeout 0` (or `colab ssh`) loop printing the latest log lines every 30s until the process exits.
   - Always enable `save_every_n_epochs = 2` writing directly to Google Drive so partial progress is never lost.
3. **Cleanup**: Run `colab stop -s <name>` immediately after downloading/verifying results to stop Compute Unit billing.
