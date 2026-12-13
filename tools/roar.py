"""Synthesized dragon roar for the start-up screen: 4-bit AY volume samples at
RATE Hz, 2 per byte (high nibble first) -> src/roar.bin; WAV preview of what
the AY plays (its logarithmic volume curve)."""
import sys, math, random, struct, wave
RATE = 6200
DUR = 1.45
AY = [0, 0.0137, 0.0205, 0.0291, 0.0423, 0.0618, 0.0847, 0.1369,
      0.1691, 0.2647, 0.3527, 0.4499, 0.5711, 0.6873, 0.8482, 1.0]
random.seed(7)
n = int(RATE * DUR)
out = []
ph = 0.0
lp = 0.0
lp2 = 0.0
for i in range(n):
    t = i / RATE
    # pitch: rises into the roar, then falls (a long low growl)
    f0 = 55 + 70 * math.sin(math.pi * min(1, t / DUR) ** 0.7) * (1 - 0.35 * t / DUR)
    f0 *= 1 + 0.06 * math.sin(2 * math.pi * 7 * t)             # vibrato
    ph += f0 / RATE
    saw = 2 * (ph % 1) - 1
    pulse = 1 if (ph % 1) < 0.3 else -1
    tone = 0.55 * saw + 0.35 * pulse
    # breath: low-passed noise
    lp += 0.25 * (random.uniform(-1, 1) - lp)
    lp2 += 0.25 * (lp - lp2)
    noise = lp2 * 2.2
    rough = 0.6 + 0.4 * math.sin(2 * math.pi * 27 * t + 3 * math.sin(2 * math.pi * 3 * t))  # rattle
    env = min(1, t / 0.12) * (1 if t < DUR - 0.5 else max(0, (DUR - t) / 0.5)) ** 1.5
    s = (0.75 * tone + 0.6 * noise) * rough * env
    s = math.tanh(1.8 * s)                                        # growl
    out.append(s)
m = max(abs(x) for x in out)
lev = []
for s in out:
    u = (s / m + 1) / 2                                           # 0..1 (the AY output is unipolar)
    lev.append(min(range(16), key=lambda k: abs(AY[k] - u)))
if len(lev) % 2: lev.append(0)
data = bytes((lev[i] << 4) | lev[i + 1] for i in range(0, len(lev), 2))
open(sys.argv[1], 'wb').write(data)
print('roar', len(lev), 'samples', len(data), 'bytes')
if len(sys.argv) > 2:
    w = wave.open(sys.argv[2], 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(b''.join(struct.pack('<h', int((AY[k] - 0.5) * 2 * 20000)) for k in lev)); w.close()
