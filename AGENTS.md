# lora-training

以 Docker（`train-lora:latest`）跑 kohya `sd-scripts` 訓練 LoRA（SD1.5 / SDXL / Flux / SD3 等；只有 SDXL 有已驗證模板）。開始前用 `nvidia-smi` 確認 GPU 與 VRAM，據此調整 batch size 與精度。流程細節與模板在 `.agents/skills/train-lora/`，訓練、資料集、驗證相關工作先讀它的 `SKILL.md`。

- 訓練：`./train.sh <trainer>.py <config>.toml`（目前的 ohwxgirl 實驗用 `sdxl_train_network.py train.toml`）；所有指令經 `run.sh` 在容器內執行，快取留在專案目錄。
- MOSS-Image 訓練：使用 `moss_image_train_network.py`（設定參考 `sd-scripts/docs/moss_image_train_network.md`，需使用 ConvRot INT8 檔案以符合 16 GB VRAM／系統記憶體限制，不支援 `w4a8_gptq` 與 `--fp8_base`）。
  - 模型來源為 Hugging Face `Comfy-Org/MOSS-Image`（`diffusion_models/moss_image_*_int8_convrot.safetensors`、`text_encoders/qwen3.5_9b_int8_convrot.safetensors`、`vae/flux2-vae.safetensors`）。
  - 若模型已存放於本機共用目錄（如 `/data/comfyui/models`），於 `.env` 設定 `EXTERNAL_MODELS_DIR`（參考 `.env.example`），`run.sh` 會自動將該目錄唯讀掛載至容器內 `/ext_models`，不需重複下載。
- 角色 trigger word 放在 caption 第一個 token，`train.toml` 的 `keep_tokens` 等於 trigger 數。
- `sd-scripts/` 是 git submodule（kohya-ss/sd-scripts），pointer 即版本。需要新功能或修正時直接 `git -C sd-scripts fetch && git -C sd-scripts checkout <ref>` 更新，再提交新 pointer；更新後以 `train.toml` 跑 smoke test（1 epoch）確認仍可訓練，通過才提交。
- **Colab 雲端訓練**：當本機 GPU 忙碌或需要 >16 GB VRAM（如 MOSS-Image `bf16`）時，可用 `google-colab-cli`（`colab`）在 Colab L4/A100 訓練；詳細指令、防踩坑規範與 Google Drive 目錄結構見 `.agents/skills/train-lora/COLAB.md`。
- 驗證用 ComfyUI；把 LoRA 複製進其 loras 目錄前，先問使用者。
