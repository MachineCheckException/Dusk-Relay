// Short, non-musical effects. Independent deterministic noise source: the
// audio device and mixing cadence must never consume the simulation RNG.
import "std:math"

@safe extern fun kd_audio(hz: int) -> int

@safe extern fun kd_queued() -> int

@safe extern fun kd_queue(data: ptr[i16], frames: int)

const RATE = 24000
const PULSE = 1
const BURST = 2
const BLAST = 3
const HIT = 4
const HURT = 5
const BOLT = 6
const ITEM = 7
const HATCH = 8
const SWITCH = 9
const STEP_FX = 10
const EMPTY = 11
const CHARGE = 12

struct Voice {
    kind, age, duration: int
    left, right, phase, smooth: f64
}

voices: Voice[16]
samples: i16[1024]
audioReady: bool
muted: bool
noiseSeed: int
voiceIndex: int

fun effect(kind: int, gain: f64 = 1.0, pan: f64 = 0.0) {
    if !audioReady || muted {
        return
    }
    duration := 0.125
    switch kind {
    case HATCH:
        duration = 0.68
    case BLAST:
        duration = 0.49
    case BURST:
        duration = 0.37
    case BOLT, HURT, CHARGE:
        duration = 0.24
    case ITEM, SWITCH:
        duration = 0.19
    case STEP_FX, EMPTY:
        duration = 0.071
    }
    voiceIndex = (voiceIndex + 1) % 16
    voices[voiceIndex] = Voice{kind: kind, duration: int(f64(RATE) * duration),
        left: gain * (1.0 - maxf(0.0, pan) * 0.82), right: gain * (1.0 + minf(0.0, pan) * 0.82)}
}

fun sample(v: *Voice) -> f64 {
    t := f64(v.age) / f64(v.duration)
    v.age += 1
    noiseSeed = (noiseSeed * 1103515245 + 12345) & 0x7fffffff
    n := f64(noiseSeed) / 1073741824.0 - 1.0
    v.smooth = v.smooth * 0.8 + n * 0.2
    tail := 1.0 - t
    freq := 63.0 + 200.0 * tail * tail * tail * tail
    wave := 0.48
    hiss := 0.29
    rumble := 0.56
    gain := tail * tail
    switch v.kind {
    case PULSE:
        freq = 83.0 + 380.0 * tail * tail * tail * tail
    case BURST:
        freq = 40.0 + 93.0 * tail * tail
        rumble = 2.4
        hiss = 0.48
    case BLAST:
        freq = 36.0 + 55.0 * tail
        rumble = 2.7
        hiss = 0.18
    case HIT:
        freq = 250.0 + 900.0 * tail
        hiss = 0.5
        wave = 0.11
    case HURT:
        freq = 49.0 + 90.0 * tail
        wave = 0.72
        rumble = 1.2
    case BOLT:
        freq = 110.0 + 730.0 * tail * tail
        rumble = 0.3
        hiss = 0.05
    case ITEM:
        freq = 400.0 + 800.0 * t
        rumble = 0.0
        hiss = 0.01
        wave = 0.38
    case HATCH:
        freq = 52.0 + 31.0 * t
        hiss = 0.08
        rumble = 1.7
        gain = minf(1.0, tail * 12.0) * 0.52
    case SWITCH:
        freq = 180.0 + 400.0 * t
        hiss = 0.07
    case STEP_FX:
        freq = 80.0
        wave = 0.29
        rumble = 1.2
        hiss = 0.13
    case EMPTY:
        freq = 600.0
        wave = 0.09
        rumble = 0.11
        hiss = 0.6
    case CHARGE:
        freq = 115.0 + 500.0 * t * t
        hiss = 0.04
        gain = t * tail
    }
    v.phase += TAU * freq / f64(RATE)
    return (wave * math.sin(v.phase) + hiss * n + rumble * v.smooth) * gain
}

fun mixAudio() {
    if !audioReady {
        return
    }
    queued := kd_queued()
    for queued < 1024 {
        for j in 0..512 {
            l, r: f64
            for i in 0..16 {
                if voices[i].age >= voices[i].duration {
                    continue
                }
                value := sample(*voices[i])
                l += voices[i].left * value
                r += voices[i].right * value
            }
            samples[2 * j] = muted ? i16(0) : i16(clampf(l * 12500.0, -31500.0, 31500.0))
            samples[2 * j + 1] = muted ? i16(0) : i16(clampf(r * 12500.0, -31500.0, 31500.0))
        }
        unsafe {
            kd_queue(addr(samples[0]), 512)
        }
        queued += 512
    }
}
