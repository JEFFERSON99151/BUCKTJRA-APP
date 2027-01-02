#!/usr/bin/env python3
"""Synthesize clean, original BUCKTJRA interface sounds at 44.1 kHz."""
from __future__ import annotations

import argparse
import math
import wave
from pathlib import Path

import numpy as np

RATE = 44_100

def write_wav(path: Path, samples: np.ndarray) -> None:
    samples = np.clip(samples, -1.0, 1.0)
    pcm = (samples * 32767).astype("<i2")
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(pcm.tobytes())

def simple_tone(frequencies: tuple[float, ...], duration: float, gain: float = .18) -> np.ndarray:
    count = int(RATE * duration)
    t = np.arange(count, dtype=np.float64) / RATE
    fade_in = np.minimum(1.0, t / .012)
    fade_out = np.minimum(1.0, np.maximum(0.0, (duration - t) / .05))
    wave_sum = sum(np.sin(2 * math.pi * frequency * t) for frequency in frequencies) / len(frequencies)
    return gain * fade_in * fade_out * wave_sum

def cart_chime() -> np.ndarray:
    duration = .85
    count = int(RATE * duration)
    t = np.arange(count, dtype=np.float64) / RATE
    output = np.zeros(count, dtype=np.float64)
    # Ascending C-major arpeggio, each note has a soft attack and exponential tail.
    notes = [(523.25, 0.00), (659.25, 0.13), (783.99, 0.26)]
    for frequency, start in notes:
        local = t - start
        active = local >= 0
        elapsed = np.maximum(local, 0)
        envelope = np.exp(-elapsed * 5.8) * np.minimum(1.0, elapsed / .009) * active
        fundamental = np.sin(2 * np.pi * frequency * elapsed)
        harmonic = .22 * np.sin(2 * np.pi * frequency * 2 * elapsed)
        output += .19 * envelope * (fundamental + harmonic)
    # Quiet, short reflections provide a restrained studio-like reverb tail.
    dry = output.copy()
    for delay, amount in ((.075, .16), (.145, .09), (.225, .045)):
        offset = int(RATE * delay)
        output[offset:] += dry[:-offset] * amount
    peak = max(float(np.max(np.abs(output))), 1e-9)
    return output * (.82 / peak)

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="android_app/assets/sounds")
    out = Path(parser.parse_args().output)\n    if not out.is_absolute():\n        out = Path(__file__).resolve().parents[1] / out
    out.mkdir(parents=True, exist_ok=True)
    write_wav(out / "tap.wav", simple_tone((880.0,), .055, .16))
    write_wav(out / "menu.wav", simple_tone((523.25, 659.25), .11, .18))
    chime = cart_chime()
    write_wav(out / "cart_add_chime.wav", chime)
    write_wav(out / "cart_add.wav", chime)
    write_wav(out / "success.wav", simple_tone((523.25, 659.25, 783.99), .32, .2))
    write_wav(out / "alert.wav", simple_tone((330.0, 247.0), .22, .18))
    write_wav(out / "checkout_success.wav", simple_tone((523.25, 659.25, 783.99, 1046.5), .72, .20))
    write_wav(out / "color_whoosh.wav", simple_tone((180.0, 260.0, 390.0), .62, .16))
    write_wav(out / "ui_tap.wav", simple_tone((920.0, 1840.0), .075, .20))
    print(f"Generated UI sounds in {out}; cart chime duration: {len(chime)/RATE:.2f}s")

if __name__ == "__main__":
    main()
