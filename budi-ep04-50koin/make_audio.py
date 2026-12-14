#!/usr/bin/env python3
"""Musik/SFX Budi Ep04 — sintesis orisinal murni (tanpa sampel, bebas lisensi).

Dentum lubang nol (drone naik), koin berdenting makin rapat, whoosh di
pergantian kubu, hening singkat sebelum countdown, beep 3-2-1 naik,
potongan loop bersih di akhir. Bukan TTS, bukan suara manusia.
Pakai: make_audio.py <durasi_detik> <out.wav>
"""
import math, random, struct, sys, wave

dur = float(sys.argv[1]) if len(sys.argv) > 1 else 19.0
out = sys.argv[2] if len(sys.argv) > 2 else "work/sfx-bed.wav"
SR = 44100
N = int(dur * SR)
L = [0.0] * N
R = [0.0] * N
rng = random.Random(5050)  # deterministik

def add(t0, length, fn, pan=0.0):
    s = int(t0 * SR)
    for i in range(int(length * SR)):
        j = s + i
        if 0 <= j < N:
            v = fn(i / SR)
            L[j] += v * (1 - max(pan, 0) * 0.6)
            R[j] += v * (1 + min(pan, 0) * 0.6)

# drone lubang nol: 49 Hz + 98 Hz, membesar sepanjang video, denyut pelan
for i in range(N):
    t = i / SR
    grow = 0.35 + 0.65 * (t / dur)
    pulse = 0.75 + 0.25 * math.sin(2 * math.pi * 0.8 * t)
    dip = 0.25 if 14.60 <= t < 14.96 else 1.0  # hening sebelum countdown (VO tiga 15,260)
    v = (0.10 * math.sin(2 * math.pi * 49 * t) + 0.05 * math.sin(2 * math.pi * 98 * t)
         + 0.03 * math.sin(2 * math.pi * 146.8 * t)) * grow * pulse * dip
    L[i] += v; R[i] += v

# pad tegang A minor -> tambah nada gesek menjelang countdown
for f, a in [(110.0, 0.045), (130.8, 0.035), (164.8, 0.035)]:
    add(0, dur, lambda t, f=f, a=a: a * math.sin(2 * math.pi * f * t)
        * min(t / 0.5, 1) * (0.4 if 12.15 <= t < 12.5 else 1))
add(10.142, 4.8, lambda t: 0.028 * math.sin(2 * math.pi * 155.6 * t) * min(t / 0.4, 1))

# koin berdenting: makin rapat & panik, berhenti saat koin terakhir menggantung
t = 0.25
while t < 18.8:
    f = rng.choice([1760, 2093, 2349, 2637, 3136])
    pan = rng.uniform(-0.8, 0.8)
    add(t, 0.22, lambda x, f=f: 0.11 * math.sin(2 * math.pi * f * x) * math.exp(-x * 22), pan)
    t += max(0.09, 0.42 - 0.02 * t) * rng.uniform(0.7, 1.3)

# whoosh hisapan di pergantian kubu & akhir (noise tersaring sederhana)
def whoosh(t0, length, amp):
    s, prev = int(t0 * SR), 0.0
    for i in range(int(length * SR)):
        j = s + i
        if 0 <= j < N:
            prev = prev * 0.82 + rng.uniform(-1, 1) * 0.18
            env = math.sin(math.pi * i / (length * SR)) ** 2
            L[j] += prev * amp * env; R[j] += prev * amp * env
for t0, ln, a in [(5.446, 0.9, 0.20), (7.664, 0.9, 0.16), (14.7, 0.5, 0.22), (18.85, 1.1, 0.26)]:
    whoosh(t0, ln, a)

# beep countdown naik 3-2-1 pas kata VO (15,260 / 16,142 / 16,814) + dentum akhir loop
for t0, f in [(15.260, 880), (16.142, 990), (16.814, 1320)]:
    add(t0, 0.20, lambda x, f=f: 0.22 * math.sin(2 * math.pi * f * x) * math.exp(-x * 9))
add(18.853, 0.6, lambda x: 0.30 * math.sin(2 * math.pi * 65 * x) * math.exp(-x * 7))
add(17.364, 0.35, lambda x: 0.16 * math.sin(2 * math.pi * 1568 * x) * math.exp(-x * 10))

peak = max(max(abs(v) for v in L), max(abs(v) for v in R), 1e-6)
g = 0.89 / peak
with wave.open(out, "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b"".join(struct.pack("<hh", int(max(-1, min(1, L[i] * g)) * 32767),
                                        int(max(-1, min(1, R[i] * g)) * 32767)) for i in range(N)))
print(f"AUDIO OK {out} {dur}s peak-normalized")
