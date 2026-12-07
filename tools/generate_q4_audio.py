"""Render the Q4 CC0 audio pack with Python 3 and NumPy.

From the repository root, run python tools/generate_q4_audio.py.
"""

import io
import struct
import wave
from pathlib import Path

import numpy as np


RATE = 44_100
TAU = 2.0 * np.pi
OUTPUT = Path(__file__).resolve().parents[1] / "game" / "assets" / "audio"


def timeline(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def fade(t, attack, release):
    fade_in = np.clip(t / attack, 0.0, 1.0)
    fade_out = np.clip((t[-1] - t) / release, 0.0, 1.0)
    return np.sin(0.5 * np.pi * fade_in) ** 2 * np.sin(0.5 * np.pi * fade_out) ** 2


def sweep(frequency):
    return TAU * np.cumsum(frequency) / RATE


def noise_band(t, rng, low, high):
    bins = np.fft.rfftfreq(t.size, 1.0 / RATE)
    high_pass = 1.0 - 1.0 / np.sqrt(1.0 + (bins / low) ** 8)
    low_pass = 1.0 / np.sqrt(1.0 + (bins / high) ** 8)
    white = np.fft.rfft(rng.standard_normal(t.size))
    filtered = np.fft.irfft(white * high_pass * low_pass, n=t.size)
    return filtered / np.std(filtered)


def bell(t, hz, decay):
    modes = [(1.0, 1.0, 1.0), (2.01, 0.35, 0.64), (2.73, 0.25, 0.42), (4.18, 0.13, 0.26)]
    return sum(
        gain * np.sin(TAU * hz * ratio * t) * np.exp(-t / (decay * length))
        for ratio, gain, length in modes
    )


def drum(t, hz, decay, rng):
    strike = sweep(hz + 93.0 * np.exp(-t / 0.021))
    membrane = np.sin(strike) + 0.31 * np.sin(strike * 1.61)
    skin = noise_band(t, rng, 390, 2300) * np.exp(-t / 0.024)
    return (membrane * np.exp(-t / decay) + 0.30 * skin) * fade(t, 0.003, 0.037)


def brass(t, hz):
    bloom = 1.0 - np.exp(-t / 0.11)
    pitch = hz * (1.0 - 0.022 * np.exp(-t / 0.052)) + 0.55 * np.sin(TAU * 4.8 * t)
    phase = sweep(pitch)
    return (
        np.sin(phase)
        + 0.54 * np.sin(phase * 2.0)
        + bloom * (0.38 * np.sin(phase * 3.0) + 0.20 * np.sin(phase * 4.0))
        + 0.10 * np.sin(phase * 5.0)
        + 0.045 * np.sin(phase * 7.0)
    )


def shield_clang(rng):
    t = timeline(0.53)
    ring = bell(t, 719, 0.124) + 0.43 * bell(t, 1277, 0.082)
    scrape = 0.30 * noise_band(t, rng, 1200, 6800) * np.exp(-t / 0.022)
    rune_phase = sweep(1110.0 + 210.0 * t + 18.0 * np.sin(TAU * 8.4 * t))
    rune = 0.14 * np.sin(rune_phase) * (t / 0.067) * np.exp(-t / 0.067)
    return (ring + scrape + rune) * fade(t, 0.0014, 0.095)


def catapult_launch(rng):
    t = timeline(0.92)
    release = np.maximum(t - 0.087, 0.0)
    flex = noise_band(t, rng, 135, 1200) * np.sin(np.pi * np.clip(t / 0.10, 0, 1)) ** 2
    arm = np.sin(TAU * 116 * release) + 0.54 * np.sin(TAU * 201 * release)
    arm *= (t > 0.087) * np.exp(-release / 0.047) * np.clip(release / 0.003, 0, 1)
    flyby = (1.0 - np.exp(-release / 0.064)) * np.exp(-release / 0.205)
    low_whistle = np.sin(sweep(54.0 + 108.0 * np.exp(-release / 0.26)))
    air = noise_band(t, rng, 95, 1600) + 0.29 * noise_band(t, rng, 1600, 4800)
    return (0.22 * flex + 0.78 * arm + flyby * (0.61 * air + 1.06 * low_whistle)) * fade(t, 0.013, 0.21)


def combo_chime(_rng):
    mix = np.zeros(round(0.61 * RATE))
    for offset, hz, gain in [(0.0, 587.33, 0.60), (0.073, 739.99, 0.67), (0.148, 880.0, 0.80)]:
        start = round(offset * RATE)
        t = timeline((mix.size - start) / RATE)
        mix[start:] += gain * bell(t, hz, 0.109) * fade(t, 0.003, 0.13)
    return mix


def wave_horn(rng):
    mix = np.zeros(round(1.49 * RATE))
    for offset, duration, hz, gain in [(0.0, 0.52, 146.83, 0.77), (0.43, 1.06, 196.0, 1.0)]:
        start = round(offset * RATE)
        t = timeline(duration)
        breath = 0.045 * noise_band(t, rng, 660, 2800)
        sub = 0.25 * np.sin(TAU * hz * 0.5 * t)
        voice = (brass(t, hz) + sub + breath) * fade(t, 0.078, 0.26)
        mix[start:start + t.size] += gain * voice
    return mix


def boss_roar(rng):
    t = timeline(1.25)
    pitch = 58.0 + 22.0 * np.exp(-((t - 0.34) / 0.23) ** 2) - 13.0 * t
    pitch += 3.5 * np.sin(TAU * 25.0 * t) + 2.3 * np.sin(TAU * 13.0 * t)
    phase = sweep(pitch)
    throat = np.sin(phase) + 0.35 * np.sin(0.5 * phase + 0.4)
    for h in range(2, 39):
        hz = pitch * h
        weight = 0.73 * np.exp(-((hz - 395.0) / 224.0) ** 2)
        weight += 0.29 * np.exp(-((hz - 1220.0) / 382.0) ** 2)
        throat += weight * np.sin(phase * h + 0.39 * h) / h ** 0.32
    rasp = noise_band(t, rng, 260, 2200) * (0.56 + 0.44 * np.sin(0.47 * phase) ** 2)
    pulses = 0.85 + 0.15 * np.sin(TAU * 8.0 * t + 0.6)
    return (0.72 * throat + 0.55 * rasp) * pulses * fade(t, 0.145, 0.50)


def card_reroll(rng):
    mix = np.zeros(round(0.46 * RATE))
    t = timeline(0.115)
    for i, offset in enumerate((0.0, 0.045, 0.112, 0.161, 0.217, 0.276)):
        start = round(offset * RATE)
        paper = noise_band(t, rng, 590 + 120 * i, 5200 + 390 * i)
        flutter = 0.70 + 0.30 * np.sin(TAU * (59 + i * 12) * t)
        slap = 0.32 * np.sin(sweep(185.0 + 160.0 * np.exp(-t / 0.012)))
        gain = 0.60 + 0.077 * i
        voice = (paper * flutter + slap) * np.exp(-t / 0.022) * fade(t, 0.003, 0.020)
        mix[start:start + t.size] += gain * voice
    return mix


def bowed_strings(t, hz):
    phase = sweep(hz + 0.42 * np.sin(TAU * 5.1 * t) + 0.25 * np.sin(TAU * 0.8 * t))
    # A small detuned section with a warm, band-limited harmonic rolloff.
    return sum(
        ((-1) ** (h + 1) / h ** 1.47)
        * (np.sin(phase * h) + 0.42 * np.sin(h * (phase * 1.0037 + 0.51)))
        for h in range(1, 14)
    )


def add_note(mix, audio, at, pan, gain):
    pan_angle = (pan + 1.0) * np.pi / 4.0
    panned = gain * audio[:, None] * np.array([np.cos(pan_angle), np.sin(pan_angle)])
    start = round(at * RATE) % len(mix)
    first = min(len(audio), len(mix) - start)
    mix[start:start + first] += panned[:first]
    mix[:len(audio) - first] += panned[first:]


def midi(note):
    return 440.0 * 2.0 ** ((note - 69.0) / 12.0)


def music_boss(rng):
    beat = 60.0 / 108.0
    bars = [
        (38, 53, 57, 62), (39, 55, 58, 63), (38, 53, 57, 64), (36, 52, 55, 58),
        (34, 50, 53, 57), (39, 51, 55, 62), (35, 50, 53, 59), (33, 49, 52, 55),
        (38, 53, 57, 65), (34, 50, 55, 62), (39, 53, 58, 67), (33, 49, 55, 64),
    ]
    mix = np.zeros((round(4 * len(bars) * beat * RATE), 2))
    timpani_t = timeline(0.58)
    tom_t = timeline(0.36)
    cymbal_t = timeline(0.87)
    string_t = timeline(4.66 * beat)
    stab_t = timeline(0.49 * beat)

    for bar, (root, third, fifth, top) in enumerate(bars):
        start = bar * 4.0 * beat
        voices = [(root, 0.02, 0.33), (third, -0.55, 0.18), (fifth, 0.50, 0.16), (top, 0.25, 0.12)]
        for note, pan, gain in voices:
            pad = bowed_strings(string_t, midi(note)) * fade(string_t, 0.65 * beat, 0.82 * beat)
            pad *= 0.88 + 0.12 * np.sin(TAU * string_t / beat + bar * 0.45)
            add_note(mix, pad, start - 0.14 * beat, pan, gain)

        bass_rhythm = (root, root, root + 12, root, root, root + 7, root + 12, root + 1)
        for step, note in enumerate(bass_rhythm):
            stroke = bowed_strings(stab_t, midi(note))
            stroke *= fade(stab_t, 0.017, 0.090) * np.exp(-stab_t / 0.14)
            pan = -0.19 if step % 2 == 0 else 0.21
            gain = 0.28 if step in (0, 4) else 0.18
            add_note(mix, stroke, start + step * beat / 2.0, pan, gain)

        brass_beats = (0.0, 2.5) if bar in (0, 3, 4, 7, 8, 11) else (1.5,)
        for strike in brass_beats:
            t = timeline(beat * (1.4 if strike == 0.0 else 0.93))
            for note, pan, gain in [(root + 12, -0.34, 0.30), (fifth, 0.32, 0.19), (top, 0.13, 0.10)]:
                chord_note = brass(t, midi(note)) * fade(t, 0.058, 0.30)
                add_note(mix, chord_note, start + strike * beat, pan, gain)

        heavy_beats = (0.0, 1.5, 2.75, 3.5) if bar >= 8 else (0.0, 1.5, 2.5)
        for strike in heavy_beats:
            tone = drum(timpani_t, midi(root - 6), 0.139, rng)
            add_note(mix, tone, start + strike * beat, 0.0, 0.77 if strike == 0.0 else 0.57)
        tom_beats = (0.75, 1.75, 2.25, 3.0, 3.5, 3.75) if bar % 4 == 3 else (0.75, 2.0, 3.25, 3.75)
        for i, strike in enumerate(tom_beats):
            pan = -0.43 if i % 2 == 0 else 0.40
            tone = drum(tom_t, 113 + 12 * (i % 3), 0.062, rng)
            add_note(mix, tone, start + strike * beat, pan, 0.29 if i % 2 else 0.36)

        if bar % 4 == 0 or bar == 11:
            metal = bell(cymbal_t, 812, 0.160)
            metal += 0.45 * noise_band(cymbal_t, rng, 2100, 8700) * np.exp(-cymbal_t / 0.134)
            time = start if bar % 4 == 0 else start + 3.5 * beat
            add_note(mix, metal * fade(cymbal_t, 0.007, 0.13), time, 0.43, 0.21)

    # Circular reflections preserve the incoming tails when the cue wraps.
    room = np.zeros_like(mix)
    for delay, gain in [(0.043, 0.13), (0.079, 0.10), (0.128, 0.072), (0.197, 0.050), (0.293, 0.030)]:
        room += np.roll(mix[:, ::-1], round(delay * RATE), axis=0) * gain
    return np.tanh((mix + room) * 0.81)


def write_wav(filename, audio, peak_db, loop=False):
    peak = np.max(np.abs(audio))
    if peak == 0 or not np.isfinite(peak):
        raise ValueError(f"Invalid signal for {filename}")
    samples = np.rint(audio * (32767.0 * 10.0 ** (peak_db / 20.0) / peak)).astype("<i2")
    cue_frames = len(samples)
    if loop:
        # Godot can read through the loop endpoint. Put the first frame there for a continuous wrap.
        samples = np.concatenate((samples, samples[:1]))
    data = io.BytesIO()
    with wave.open(data, "wb") as output:
        output.setnchannels(1 if samples.ndim == 1 else samples.shape[1])
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(samples.tobytes())
    riff = data.getvalue()
    if loop:
        # RIFF smpl chunk. The stored end sample is inclusive.
        points = (0, 0, round(1_000_000_000 / RATE), 60, 0, 0, 0, 1, 0, 0, 0, 0, cue_frames - 1, 0, 0)
        sampler = struct.pack("<15I", *points)
        chunk = b"smpl" + struct.pack("<I", len(sampler)) + sampler
        riff = riff[:4] + struct.pack("<I", len(riff) + len(chunk) - 8) + riff[8:] + chunk
    (OUTPUT / filename).write_bytes(riff)
    print(f"{filename}: {cue_frames / RATE:.3f} s, peak {peak_db:.1f} dBFS")


def main():
    sounds = [
        (shield_clang, -3.0), (catapult_launch, -3.0), (combo_chime, -5.0),
        (wave_horn, -3.5), (boss_roar, -3.0), (card_reroll, -6.0),
        (music_boss, -2.5),
    ]
    for seed, (render, level) in enumerate(sounds, start=4040):
        audio = render(np.random.default_rng(seed))
        write_wav(f"{render.__name__}.wav", audio, level, loop=render is music_boss)


if __name__ == "__main__":
    main()
