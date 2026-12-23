"""Synthesise the alley's placeholder sound effects (original, no samples used).

Usage: make_sounds.py OUT_DIR
"""
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 32000
rng = np.random.default_rng(27)


def seconds(length: float) -> np.ndarray:
    return np.arange(int(RATE * length)) / RATE


def noise(count: int, low: float, high: float) -> np.ndarray:
    """Band-limited noise; loops cleanly because it is built from whole FFT bins."""
    spectrum = np.fft.rfft(rng.standard_normal(count))
    freq = np.fft.rfftfreq(count, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(freq, 1)) ** 4) / (1 + (freq / high) ** 4)
    out = np.fft.irfft(spectrum, count)
    return out / np.abs(out).max()


def ring(t: np.ndarray, partials: list[tuple[float, float, float]]) -> np.ndarray:
    return sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * d) for f, a, d in partials)


def save(out: Path, name: str, data: np.ndarray, peak: float = 0.9, fade: bool = True) -> None:
    data = np.tanh(data / np.abs(data).max() * 1.4)
    data = data / np.abs(data).max() * peak
    if fade:
        tail = min(len(data) // 4, 1600)
        data[-tail:] *= np.linspace(1, 0, tail)
    with wave.open(str(out / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((data * 32767).astype("<i2").tobytes())


def main(out: Path) -> None:
    # Diesel idle: 2 s holding whole cycles so it loops.
    t = seconds(2.0)
    engine = sum(np.sin(2 * np.pi * 14 * k * t + k * k) / k**0.8 for k in range(1, 22))
    knock = noise(len(t), 300, 2200) * (0.5 + 0.5 * np.sin(2 * np.pi * 28 * t)) ** 6
    save(out, "engine", engine * 0.35 + knock * 0.9 + noise(len(t), 30, 160) * 0.7, 0.8, False)
    # Hydraulic pump whine.
    whine = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(310, 1), (620, 0.6), (933, 0.35), (1240, 0.3), (1866, 0.12)])
    whine *= 1 + 0.18 * np.sin(2 * np.pi * 21 * t)
    save(out, "hydraulic", whine * 0.6 + noise(len(t), 500, 3000) * 0.55, 0.6, False)
    beep = seconds(1.0)
    save(out, "beeper", np.sin(2 * np.pi * 1250 * beep) * ((beep > 0.05) & (beep < 0.5)), 0.5, False)
    city = seconds(6.0)
    save(out, "city", noise(len(city), 60, 500) + 0.25 * noise(len(city), 500, 1500), 0.7, False)

    t = seconds(0.55)  # forks sliding home
    save(out, "clunk", ring(t, [(96, 1, 13), (212, 0.8, 16), (437, 0.5, 20), (911, 0.3, 26)]) + noise(len(t), 200, 3500) * np.exp(-t * 38))
    t = seconds(1.7)  # arm hits the top stop: big steel boom
    clang = ring(t, [(52, 1.6, 4), (118, 1.1, 4.5), (241, 0.9, 5), (389, 0.7, 6), (655, 0.5, 6), (1093, 0.35, 8), (1740, 0.2, 11)])
    save(out, "clang", clang + 1.4 * noise(len(t), 80, 5000) * np.exp(-t * 26), 0.95)
    t = seconds(1.3)  # dumpster slams on the asphalt
    slam = 2.2 * np.sin(2 * np.pi * (38 * t + 9 * (1 - np.exp(-t * 16)))) * np.exp(-t * 7)
    slam += ring(t, [(143, 0.8, 8), (287, 0.6, 9), (502, 0.4, 11), (870, 0.25, 14)]) + 1.5 * noise(len(t), 60, 4000) * np.exp(-t * 22)
    save(out, "slam", slam, 0.95)
    t = seconds(0.4)  # lid flap
    save(out, "lid", noise(len(t), 250, 2200) * np.exp(-t * 30) + ring(t, [(180, 0.7, 20), (330, 0.4, 24)]))
    t = seconds(0.35)
    save(out, "bag", noise(len(t), 90, 900) * np.exp(-t * 20) + 0.8 * np.sin(2 * np.pi * 70 * t) * np.exp(-t * 18) + 0.3 * noise(len(t), 2500, 7000) * np.exp(-t * 14))
    t = seconds(0.5)
    save(out, "junk", ring(t, [(230, 1, 11), (540, 0.7, 13), (1270, 0.4, 17)]) + noise(len(t), 300, 5000) * np.exp(-t * 28))
    t = seconds(1.6)  # packer crunch
    crackle = sum(np.where(t > s, noise(len(t), 400, 5000) * np.exp(-np.maximum(t - s, 0) * 45), 0) * rng.uniform(0.3, 1) for s in rng.uniform(0.1, 1.3, 26))
    save(out, "crunch", crackle + 0.6 * noise(len(t), 60, 320) * np.sin(np.pi * t / 1.6) ** 0.5)
    t = seconds(0.5)  # money
    save(out, "cash", ring(t, [(1568, 1, 9), (3136, 0.4, 14)]) + np.where(t > 0.09, ring(np.maximum(t - 0.09, 0), [(2093, 1.1, 8), (4186, 0.4, 13)]), 0), 0.6)
    t = seconds(1.3)  # truck horn
    horn = sum(np.sign(np.sin(2 * np.pi * f * t)) * 0.4 + np.sin(2 * np.pi * f * t) for f in (185, 233, 277))
    save(out, "horn", horn * np.minimum(1, t * 18) * np.minimum(1, (1.3 - t) * 12), 0.8)
    t = seconds(1.6)  # job done: C-E-G-C on a toy brass
    notes = [(0.0, 392.0), (0.16, 523.25), (0.32, 659.25), (0.48, 783.99)]
    tune = np.zeros_like(t)
    for start, freq in notes:
        local = np.maximum(t - start, 0)
        tune += np.where(t > start, sum(np.sin(2 * np.pi * freq * k * local) / k**1.4 for k in range(1, 7)) * np.exp(-local * (2.4 if start > 0.4 else 7)) * np.minimum(1, local * 60), 0)
    save(out, "fanfare", tune, 0.7)
    t = seconds(0.7)  # fork pins: ratchet click, then a fat double clunk
    lock = sum(np.where(t > s, ring(np.maximum(t - s, 0), [(f, a, 34), (f * 2.3, a * 0.6, 48)]) + a * noise(len(t), 700, 6000) * np.exp(-np.maximum(t - s, 0) * 130), 0)
               for s, f, a in [(0.0, 900, 0.35), (0.035, 1050, 0.4)])
    for s, a in [(0.075, 1.6), (0.15, 0.7)]:
        u = np.maximum(t - s, 0)
        lock += np.where(t > s, a * (1.5 * np.sin(2 * np.pi * (62 * u + 2.2 * (1 - np.exp(-u * 40)))) * np.exp(-u * 13)
                         + ring(u, [(158, 0.8, 15), (322, 0.6, 18), (705, 0.35, 24)]) + noise(len(t), 150, 3500) * np.exp(-u * 60)), 0)
    save(out, "lock", lock, 0.95)
    t = seconds(1.0)  # steel sliding on steel, loops
    save(out, "scrape", noise(len(t), 500, 2600) * (0.7 + 0.3 * np.sin(2 * np.pi * 17 * t)) + 0.4 * noise(len(t), 2500, 6000), 0.5, False)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
