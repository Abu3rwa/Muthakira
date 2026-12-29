import json
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np
from faster_whisper import WhisperModel

AUDIO = sys.argv[1]
OUT = Path(sys.argv[2])
MODEL = sys.argv[3] if len(sys.argv) > 3 else "base"


def decode_pcm16k(path: str) -> np.ndarray:
    """PyAV in this install rejects faster-whisper's kwargs, so decode via ffmpeg."""
    tmp = Path(tempfile_name())
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", path,
         "-ac", "1", "-ar", "16000", "-f", "s16le", str(tmp)],
        check=True,
    )
    raw = tmp.read_bytes()
    tmp.unlink(missing_ok=True)
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0


def tempfile_name() -> str:
    import tempfile, os
    return os.path.join(tempfile.gettempdir(), "asr_pcm16k.raw")


model = WhisperModel(MODEL, device="cpu", compute_type="int8")

audio = decode_pcm16k(AUDIO)
print(f"decoded samples={len(audio)} -> {len(audio) / 16000:.2f}s", flush=True)

segments, info = model.transcribe(
    audio,
    language="ar",
    beam_size=5,
    word_timestamps=True,
    condition_on_previous_text=False,
    vad_filter=False,
)

payload = {
    "audio": AUDIO,
    "detected_language": info.language,
    "language_probability": info.language_probability,
    "duration": info.duration,
    "words": [],
    "segments": [],
}

for seg in segments:
    words = [
        {"w": w.word, "s": round(w.start, 3), "e": round(w.end, 3)}
        for w in (seg.words or [])
    ]
    payload["segments"].append(
        {"s": round(seg.start, 3), "e": round(seg.end, 3), "t": seg.text.strip()}
    )
    payload["words"].extend(words)
    print(f"[{seg.start:7.2f} -> {seg.end:7.2f}] {seg.text.strip()}", flush=True)

OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=1), encoding="utf-8")
print(f"\nwrote {OUT}  words={len(payload['words'])}")
