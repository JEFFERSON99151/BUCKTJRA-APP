#!/usr/bin/env python3
"""Create short original UI sound effects using Python's standard library."""
from pathlib import Path
import argparse
import math
import struct
import wave

RATE = 44100

def tone(path: Path, frequencies: tuple[float, ...], duration: float, gain: float = 0.22) -> None:
    frames = int(RATE * duration)
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        data = bytearray()
        for i in range(frames):
            t = i / RATE
            fade = min(1.0, i / max(1, int(RATE * 0.012)), (frames - i) / max(1, int(RATE * 0.05)))
            sample = sum(math.sin(2 * math.pi * f * t) for f in frequencies) / len(frequencies)
            data.extend(struct.pack("<h", int(32767 * gain * fade * sample)))
        wav.writeframes(data)

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="output/sounds")
    out = Path(parser.parse_args().output)
    out.mkdir(parents=True, exist_ok=True)
    tone(out / "tap.wav", (880.0,), 0.055, 0.16)
    tone(out / "menu.wav", (523.25, 659.25), 0.11, 0.18)
    tone(out / "cart_add.wav", (659.25, 880.0, 1046.5), 0.18, 0.2)
    tone(out / "success.wav", (523.25, 659.25, 783.99), 0.32, 0.2)
    tone(out / "alert.wav", (330.0, 247.0), 0.22, 0.18)
    print(f"Generated UI SFX in {out}")

if __name__ == "__main__":
    main()
