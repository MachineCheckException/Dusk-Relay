import "std:fmt"

@safe extern fun kd_open(w, h, hidden: int) -> int

@safe extern fun kd_close()

@safe extern fun kd_present(data: ptr[u32])

@safe extern fun kd_capture(active: int)

@safe extern fun kd_fullscreen()

@safe extern fun kd_event() -> int

@safe extern fun kd_mouse() -> int

@safe extern fun kd_clock() -> int

@safe extern fun kd_sleep(ms: int)

held: bool[768]
pending: Input
captured: bool
quitting: bool
sensitivity: f64

fun clearKeys() {
    for k in 0..768 {
        held[k] = false
    }
    pending = Input{}
}

fun syncMouse() {
    active := mode == PLAY && !mapShown
    if active != captured {
        captured = active
        kd_capture(active ? 1 : 0)
        clearKeys()
    }
}

fun keyEvent(code: int) {
    if code == 1024 {
        quitting = true
        return
    }
    if code == 1025 {
        clearKeys()
        if mode == PLAY {
            mode = PAUSE
            mapShown = false
        }
        return
    }
    if code == 1026 {
        if mode == PLAY && !mapShown {
            pending.change = true
        }
        return
    }
    k := absi(code)
    if k >= 768 || k == 0 {
        return
    }
    held[k] = code > 0
    if code < 0 {
        return
    }
    if k == 68 {
        kd_fullscreen()
        return
    }
    if k == 19 {
        indexed = !indexed
        return
    }
    if k == 16 {
        muted = !muted
        return
    }
    if mode == TITLE {
        if k == 40 || k == 513 || k == 44 {
            startRound()
        }
        else if k == 41 {
            quitting = true
        }
        return
    }
    if mode == WON || mode == DEAD {
        if k == 40 || k == 21 {
            startRound()
        }
        else if k == 41 {
            startRound()
            mode = TITLE
        }
        return
    }
    if mode == PAUSE {
        if k == 41 || k == 40 {
            mode = PLAY
        }
        if k == 21 {
            startRound()
        }
        if k == 20 {
            startRound()
            mode = TITLE
        }
        return
    }
    if k == 43 {
        mapShown = !mapShown
        return
    }
    if k == 41 {
        if mapShown {
            mapShown = false
        } else {
            mode = PAUSE
        }
        return
    }
    if mapShown {
        return
    }
    switch k {
    case 8, 44:
        pending.use = true
    case 513, 224, 228:
        pending.fire = true
    case 30:
        pending.gun = 1
    case 31:
        pending.gun = 2
    case 515, 20:
        pending.change = true
    }
}

fun inputTick() -> Input {
    result := pending
    pending = Input{}
    if held[26] || held[82] {
        result.forward += 1.0
    }
    if held[22] || held[81] {
        result.forward -= 1.0
    }
    if held[4] {
        result.strafe -= 1.0
    }
    if held[7] {
        result.strafe += 1.0
    }
    if held[80] {
        result.turn -= 0.037
    }
    if held[79] {
        result.turn += 0.037
    }
    result.fast = held[225] || held[229]
    result.fire = result.fire || held[513] || held[224] || held[228]
    return result
}

fun interactive(smoke, full: bool) -> void or string {
    if kd_open(W, H, smoke ? 1 : 0) == 0 {
        return fail "SDL initialization failed"
    }
    defer kd_close()
    if full && !smoke {
        kd_fullscreen()
    }
    audioReady = kd_audio(RATE) != 0
    if !audioReady {
        fmt.println("No audio device; continuing silently")
    }
    start := kd_clock()
    prev := start
    lag := 0.0
    frames := 0
    for !quitting {
        now := kd_clock()
        lag += minf(0.10, f64(now - prev) * 0.000001)
        prev = now
        for {
            code := kd_event()
            if code == 0 {
                break
            }
            keyEvent(code)
            syncMouse()
        }
        if smoke && frames == 1 {
            keyEvent(40)
        }
        syncMouse()
        if captured {
            m := kd_mouse()
            y := m & 65535
            pending.turn += f64(m >> 16) * sensitivity
            pending.look -= f64(y >= 32768 ? y - 65536 : y) * sensitivity * FOCAL * 0.8
        }
        for lag >= STEP {
            if mode == PLAY && !mapShown {
                simulation(inputTick())
            }
            lag -= STEP
        }
        syncMouse()
        frame(f64(now - start) * 0.000001)
        unsafe {
            kd_present(addr(pixels[0]))
        }
        mixAudio()
        frames += 1
        if smoke && frames >= 20 {
            break
        }
        period := mode == PLAY && !mapShown ? 8333 : 33333
        remaining := period - (kd_clock() - now)
        if remaining >= 1000 {
            kd_sleep(remaining / 1000)
        }
    }
    return ok
}
