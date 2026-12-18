#!/usr/bin/env python3
"""Generate placeholder SFX WAVs procedurally into assets/audio/sfx/.

Requires numpy and scipy. Re-run after editing recipes:
    python3 dev_tools/audio/generate_sfx.py
"""

from pathlib import Path
import wave

import numpy as np
from scipy import signal

SR = 44100
OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"


def n_samples(dur: float) -> int:
    return int(round(dur * SR))


def sweep(f0: float, f1: float, dur: float, curve: str = "exp") -> np.ndarray:
    u = np.linspace(0.0, 1.0, n_samples(dur))
    if curve == "exp":
        return f0 * (f1 / f0) ** u
    return f0 + (f1 - f0) * u


def _phase(freq, dur: float, phase: float = 0.0) -> np.ndarray:
    f = np.asarray(freq, dtype=float)
    n = n_samples(dur)
    if f.ndim == 0:
        return 2.0 * np.pi * float(f) * np.arange(n) / SR + phase
    return 2.0 * np.pi * np.cumsum(f) / SR + phase


def sine(freq, dur: float, phase: float = 0.0) -> np.ndarray:
    return np.sin(_phase(freq, dur, phase))


def square(freq, dur: float, phase: float = 0.0) -> np.ndarray:
    return np.sign(np.sin(_phase(freq, dur, phase)))


def triangle(freq, dur: float, phase: float = 0.0) -> np.ndarray:
    return (2.0 / np.pi) * np.arcsin(np.sin(_phase(freq, dur, phase)))


def saw(freq, dur: float, phase: float = 0.0) -> np.ndarray:
    ph = _phase(freq, dur, phase) / (2.0 * np.pi)
    return 2.0 * (ph - np.floor(ph + 0.5))


def noise(dur: float, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).uniform(-1.0, 1.0, n_samples(dur))


def env_exp(dur: float, attack: float = 0.002, decay: float | None = None) -> np.ndarray:
    n = n_samples(dur)
    t = np.arange(n) / SR
    if decay is None:
        decay = max(dur * 0.35, 1e-4)
    env = np.exp(-t / decay)
    a = min(max(1, int(round(attack * SR))), n)
    env[:a] *= np.linspace(0.0, 1.0, a)
    f = min(max(1, int(round(min(0.008, dur * 0.25) * SR))), n)
    env[-f:] *= np.linspace(1.0, 0.0, f)
    return env


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    cutoff = float(np.clip(cutoff, 20.0, SR * 0.45))
    sos = signal.butter(order, cutoff, btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    cutoff = float(np.clip(cutoff, 20.0, SR * 0.45))
    sos = signal.butter(order, cutoff, btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def swept_noise(dur: float, f_start: float, f_end: float, seed: int) -> np.ndarray:
    x = noise(dur, seed)
    hi = lowpass(x, max(f_start, f_end))
    lo = lowpass(x, min(f_start, f_end))
    u = np.linspace(0.0, 1.0, len(x))
    return hi * (1.0 - u) + lo * u


def place(sig: np.ndarray, at_sec: float) -> np.ndarray:
    start = int(round(at_sec * SR))
    out = np.zeros(start + len(sig))
    out[start:] = sig
    return out


def mix(*sigs: np.ndarray) -> np.ndarray:
    out = np.zeros(max(len(s) for s in sigs))
    for s in sigs:
        out[: len(s)] += s
    return out


def normalize(x: np.ndarray, peak_db: float) -> np.ndarray:
    peak = float(np.max(np.abs(x)))
    if peak > 0.0:
        x = x * (10.0 ** (peak_db / 20.0) / peak)
    return x


def chime(freq: float, dur: float, decay: float) -> np.ndarray:
    sig = sine(freq, dur) * 0.6 + triangle(freq * 2.0, dur) * 0.15 + sine(freq * 2.0, dur) * 0.15
    return sig * env_exp(dur, attack=0.002, decay=decay)


def jeep_cannon() -> np.ndarray:
    dur = 0.11
    body = square(sweep(680.0, 230.0, dur), dur) * 0.55
    sub = sine(sweep(180.0, 70.0, dur), dur) * 0.5
    click = noise(0.012, 1) * env_exp(0.012, 0.0005, 0.004) * 0.5
    sig = lowpass(mix(body, sub, click), 4500.0)
    sig = sig * env_exp(dur, attack=0.001, decay=0.03)
    return normalize(sig, -4.0)


def heli_missile() -> np.ndarray:
    dur = 0.16
    f = sweep(950.0, 260.0, dur)
    body = saw(f, dur) * 0.45 + sine(f * 0.5, dur) * 0.25
    body = body * env_exp(dur, attack=0.001, decay=0.045)
    whoosh = lowpass(noise(dur, 2), 3500.0) * 0.35 * env_exp(dur, attack=0.005, decay=0.06)
    return normalize(lowpass(body + whoosh, 5000.0), -5.0)


def heli_gun45() -> np.ndarray:
    dur = 0.07
    f = sweep(1300.0, 650.0, dur)
    sig = triangle(f, dur) * 0.6 + square(f, dur) * 0.15
    sig = lowpass(sig, 5000.0) * env_exp(dur, attack=0.0008, decay=0.018)
    return normalize(sig, -6.0)


def enemy_missile_launch() -> np.ndarray:
    dur = 0.28
    u = np.linspace(0.0, 1.0, n_samples(dur))
    freq = np.where(
        u < 0.35,
        300.0 + (700.0 - 300.0) * (u / 0.35),
        700.0 * (260.0 / 700.0) ** ((u - 0.35) / 0.65),
    )
    tone = np.sin(2.0 * np.pi * np.cumsum(freq) / SR)
    hiss = lowpass(noise(dur, 3), 2500.0) * 0.4
    sig = (tone * 0.55 + hiss) * env_exp(dur, attack=0.01, decay=0.11)
    return normalize(lowpass(sig, 4000.0), -4.0)


def homing_missile_launch() -> np.ndarray:
    dur = 0.36
    t = np.arange(n_samples(dur)) / SR
    freq = sweep(220.0, 560.0, dur) * (1.0 + 0.02 * np.sin(2.0 * np.pi * 18.0 * t))
    tone = np.sin(2.0 * np.pi * np.cumsum(freq) / SR) * 0.35
    tone += saw(freq, dur) * 0.2
    hiss = lowpass(noise(dur, 4), 2200.0) * 0.25
    sig = (tone + hiss) * env_exp(dur, attack=0.02, decay=0.18)
    return normalize(lowpass(sig, 3000.0), -4.0)


def explosion_small() -> np.ndarray:
    dur = 0.42
    body = lowpass(swept_noise(dur, 4200.0, 350.0, 5), 2200.0)
    body *= env_exp(dur, attack=0.001, decay=0.11)
    thump = sine(sweep(130.0, 45.0, dur), dur) * 0.8 * env_exp(dur, attack=0.001, decay=0.09)
    crack = highpass(noise(0.03, 6), 1200.0) * env_exp(0.03, 0.0005, 0.008) * 0.5
    sig = mix(body, thump, place(crack, 0.0))
    return normalize(sig, -3.0)


def explosion_player() -> np.ndarray:
    dur = 0.95
    body = lowpass(swept_noise(dur, 3600.0, 160.0, 7), 1800.0)
    body *= env_exp(dur, attack=0.002, decay=0.28)
    sub = sine(sweep(110.0, 30.0, dur), dur) * 0.9 * env_exp(dur, attack=0.002, decay=0.22)
    rumble = lowpass(noise(dur, 8), 180.0) * 0.8 * env_exp(dur, attack=0.01, decay=0.35)
    crack = highpass(noise(0.05, 9), 900.0) * env_exp(0.05, 0.0005, 0.012) * 0.6
    sig = mix(body, sub, rumble, place(crack, 0.0))
    return normalize(sig, -2.0)


def shield_pickup() -> np.ndarray:
    notes = [(880.0, 0.0), (1108.73, 0.055), (1318.51, 0.11)]
    sig = mix(*(place(chime(freq, 0.18, 0.06), at) for freq, at in notes))
    return normalize(sig, -5.0)


def shield_break() -> np.ndarray:
    dur = 0.5
    burst = swept_noise(dur, 6500.0, 1200.0, 10) * 0.8 * env_exp(dur, attack=0.001, decay=0.12)
    ping = sine(sweep(1700.0, 420.0, dur), dur) * 0.6 * env_exp(dur, attack=0.001, decay=0.09)
    glass = highpass(noise(dur, 11), 3000.0) * 0.4 * env_exp(dur, attack=0.001, decay=0.07)
    return normalize(mix(burst, ping, glass), -3.0)


def power_shot_pickup() -> np.ndarray:
    notes = [(660.0, 0.0), (880.0, 0.045), (1108.73, 0.09), (1320.0, 0.135)]
    sig = mix(*(place(chime(freq, 0.12, 0.045), at) for freq, at in notes))
    return normalize(sig, -5.0)


def shield_contact_tick() -> np.ndarray:
    dur = 0.08
    buzz = square(240.0, dur) * 0.5
    crack = highpass(noise(dur, 12), 1400.0) * 0.8
    sig = lowpass(buzz + crack, 4500.0) * env_exp(dur, attack=0.001, decay=0.02)
    return normalize(sig, -6.0)


def menu_move() -> np.ndarray:
    dur = 0.05
    sig = triangle(sweep(520.0, 640.0, dur), dur) * env_exp(dur, attack=0.001, decay=0.012)
    return normalize(sig, -6.0)


def menu_accept() -> np.ndarray:
    a = triangle(660.0, 0.08) * env_exp(0.08, 0.001, 0.025)
    b = triangle(990.0, 0.1) * env_exp(0.1, 0.001, 0.03)
    return normalize(mix(place(a, 0.0), place(b, 0.05)), -5.0)


def menu_back() -> np.ndarray:
    dur = 0.09
    sig = triangle(sweep(620.0, 420.0, dur), dur) * env_exp(dur, attack=0.001, decay=0.03)
    return normalize(sig, -5.0)


def game_over() -> np.ndarray:
    notes = [(392.0, 0.0), (329.63, 0.18), (277.18, 0.36), (220.0, 0.58)]
    parts = []
    for freq, at in notes:
        dur = 0.45
        tone = sine(freq, dur) * 0.6 + triangle(freq, dur) * 0.3
        parts.append(place(tone * env_exp(dur, attack=0.005, decay=0.18), at))
    return normalize(mix(*parts), -4.0)


def continue_sound() -> np.ndarray:
    notes = [(330.0, 0.0), (440.0, 0.06), (554.37, 0.12), (660.0, 0.2)]
    sig = mix(*(place(chime(freq, 0.28, 0.1), at) for freq, at in notes))
    return normalize(sig, -5.0)


def player_out() -> np.ndarray:
    dur = 0.6
    u = np.linspace(0.0, 1.0, n_samples(dur))
    freq = 360.0 * (150.0 / 360.0) ** u
    tone = square(freq, dur) * 0.4 + saw(freq, dur) * 0.45
    tone = lowpass(tone, 1600.0)
    thump = sine(sweep(120.0, 45.0, dur), dur) * 0.6
    sig = (tone + thump) * env_exp(dur, attack=0.004, decay=0.3)
    return normalize(sig, -2.0)


def extra_life() -> np.ndarray:
    notes = [(523.25, 0.0), (659.25, 0.07), (783.99, 0.14), (1046.5, 0.21)]
    sig = mix(*(place(chime(freq, 0.32, 0.13), at) for freq, at in notes))
    return normalize(sig, -4.0)


def victory() -> np.ndarray:
    notes = [(523.25, 0.0), (659.25, 0.09), (783.99, 0.18), (1046.5, 0.27), (783.99, 0.43), (1046.5, 0.53)]
    sig = mix(*(place(chime(freq, 0.38, 0.14), at) for freq, at in notes))
    return normalize(sig, -4.0)


SOUNDS = {
    "jeep_cannon": jeep_cannon,
    "heli_missile": heli_missile,
    "heli_gun45": heli_gun45,
    "enemy_missile_launch": enemy_missile_launch,
    "homing_missile_launch": homing_missile_launch,
    "explosion_small": explosion_small,
    "explosion_player": explosion_player,
    "shield_pickup": shield_pickup,
    "shield_break": shield_break,
    "power_shot_pickup": power_shot_pickup,
    "shield_contact_tick": shield_contact_tick,
    "menu_move": menu_move,
    "menu_accept": menu_accept,
    "menu_back": menu_back,
    "game_over": game_over,
    "player_out": player_out,
    "extra_life": extra_life,
    "victory": victory,
    "continue": continue_sound,
}


def write_wav(path: Path, sig: np.ndarray) -> None:
    pcm = np.round(np.clip(sig, -1.0, 1.0) * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(pcm.tobytes())


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, build in SOUNDS.items():
        sig = build()
        path = OUT_DIR / f"{name}.wav"
        write_wav(path, sig)
        print(f"{path.relative_to(OUT_DIR.parents[2])}: {len(sig) / SR:.2f}s")


if __name__ == "__main__":
    main()
