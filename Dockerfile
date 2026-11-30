FROM runpod/worker-comfyui:5.10.0-base

# 1. Upgrade ComfyUI to v0.46.0
RUN cd /comfyui \
    && git fetch --depth 1 origin tag v0.46.0 \
    && git checkout v0.46.0

# 2. Install silveroxides/ComfyUI-UtilsCollection
RUN git clone --depth 1 https://github.com/silveroxides/ComfyUI-UtilsCollection.git \
    /comfyui/custom_nodes/ComfyUI-UtilsCollection

# 3. Install ComfyUI v0.46.0 + custom node requirements into /opt/venv
#    (Keep transformers<5 and huggingface-hub<1.0 pinned so unpinned huggingface_hub doesn't break startup)
RUN uv pip install -r /comfyui/requirements.txt \
    && uv pip install -r /comfyui/custom_nodes/ComfyUI-UtilsCollection/requirements.txt \
    && uv pip install matplotlib \
    && uv pip install "transformers>=4.50.3,<5" "huggingface-hub<1.0"

# 4. Expand extra_model_paths.yaml so Network Volume finds modern encoders, diffusion_models & LoRAs
RUN printf '%s\n' \
    'runpod_worker_comfy:' \
    '  base_path: /runpod-volume' \
    '  checkpoints: models/checkpoints/' \
    '  diffusion_models: models/diffusion_models/' \
    '  unet: models/unet/' \
    '  clip: models/clip/' \
    '  text_encoders: models/text_encoders/' \
    '  audio_encoders: models/audio_encoders/' \
    '  clip_vision: models/clip_vision/' \
    '  clip_projections: models/clip_projections/' \
    '  vae: models/vae/' \
    '  loras: models/loras/' \
    '  latent_upscale_models: models/latent_upscale_models/' \
    '  upscale_models: models/upscale_models/' \
    '  controlnet: models/controlnet/' \
    '  model_patches: models/model_patches/' \
    '  embeddings: models/embeddings/' \
    '  configs: models/configs/' \
    > /comfyui/extra_model_paths.yaml

# 5. Remove default flux1-dev test file (since models will be on Network Volume, not baked in)
RUN rm -f /test_input.json

# 6. Smoke-test on CPU during build to verify ComfyUI v0.46.0 + UtilsCollection load cleanly
RUN cd /comfyui && timeout 300 python main.py --quick-test-for-ci --cpu
