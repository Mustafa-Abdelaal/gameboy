#!/usr/bin/env bash
# Install the voice tools outside the repo (about 25 GB with the models). Usage: tools/voice/setup.sh <folder> [measure|chatterbox|qwen|f5 ...]
set -u
V="$1"; shift
export UV_CACHE_DIR="$V/uvcache" UV_LINK_MODE=hardlink
mkdir -p "$V/envs" "$V/models" "$V/takes"
CUDA=https://download.pytorch.org/whl/cu124
for what in "${@:-measure}"; do
	py="$V/envs/$what/bin/python"
	[ -x "$py" ] || uv venv -p 3.11 "$V/envs/$what"
	case "$what" in
	measure) uv pip install -p "$py" torch==2.6.0 torchaudio==2.6.0 --index-url $CUDA && uv pip install -p "$py" torch==2.6.0 torchaudio==2.6.0 faster-whisper speechbrain soundfile pyloudnorm librosa huggingface_hub requests pillow pykakasi "numpy<2.3" ;;
	chatterbox) uv pip install -p "$py" torch==2.6.0 torchaudio==2.6.0 --index-url $CUDA && uv pip install -p "$py" torch==2.6.0 torchaudio==2.6.0 "setuptools<80" chatterbox-tts soundfile ;;
	qwen) uv pip install -p "$py" torch==2.6.0 torchaudio==2.6.0 --index-url $CUDA && uv pip install -p "$py" qwen-tts soundfile ;;
	f5) uv pip install -p "$py" torch==2.6.0 torchaudio==2.6.0 --index-url $CUDA && uv pip install -p "$py" f5-tts torch==2.6.0 torchaudio==2.6.0 ;;
	*) echo "unknown: $what"; exit 1 ;;
	esac && echo "READY $what" || echo "FAILED $what"
done
