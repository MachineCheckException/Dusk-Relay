import "std:math"

fun flare(x, y, r, c, strength: int, d: f64) {
    if r < 1 || d < 0.015 {
        return
    }
    for j in maxi(y - r, 0)..mini(H, y + r + 1) {
        for i in maxi(x - r, 0)..mini(W, x + r + 1) {
            k := j * W + i
            rr := (j - y) * (j - y) + (i - x) * (i - x)
            if rr >= r * r || d > depth[k] + 0.03 {
                continue
            }
            t := strength * (r * r - rr) / (r * r)
            color := int(pixels[k])
            pixels[k] = u32(rgb(red(color) + red(c) * t / 256, green(color) + green(c) * t / 256, blue(color) + blue(c) * t / 256))
        }
    }
}

fun blob(x, y, r: int, d: f64) {
    height := maxi(1, r / 4)
    for j in maxi(0, y - height)..mini(H, y + height + 1) {
        for i in maxi(0, x - r)..mini(W, x + r + 1) {
            k := j * W + i
            if depth[k] < d - 0.44 || depth[k] > d + 0.58 {
                continue
            }
            e := (j - y) * (j - y) * 16 + (i - x) * (i - x)
            if e < r * r {
                pixels[k] = u32(dim(int(pixels[k]), 112 + e * 105 / (r * r)))
            }
        }
    }
}

fun billboard(i: int) {
    rel := minus(actors[i].p, cam.p)
    d := dot(rel, cam.face)
    if d <= 0.065 || d >= FAR || absf(dot(rel, cam.right)) > d + 1.5 {
        return
    }
    scale := FOCAL / d
    x := int(f64(W) * 0.5 + dot(rel, cam.right) * scale)
    z := actors[i].z
    kind := actors[i].kind
    h := actors[i].height
    if kind == FUSE {
        z += 0.21 + math.sin(cam.seconds * 3.0) * 0.081
    }
    y := int(cam.horizon + (cam.eye - z - h * 0.5) * scale)
    sy := maxi(1, int(scale * h))
    sx := kind == DRONE ? sy * 14 / 10 : kind == BARREL ? sy * 9 / 10 : kind == RUBBLE ? sy * 3 : sy
    if kind >= AMMO && kind <= SCATTER {
        sx = sy * 14 / 10
    }
    left := x - sx / 2
    top := y - sy / 2
    if left + sx < 0 || left >= W || top + sy < 0 || top >= H {
        return
    }
    floor := int(cam.horizon + (cam.eye - zones[actors[i].zone].low) * scale)
    blob(x, floor, maxi(2, int(actors[i].radius * scale * 1.38)), d)
    lux := maxi(159, zones[actors[i].zone].light + 19)
    for py in maxi(0, top)..mini(H, top + sy) {
        v := (py - top) * S / sy
        for pxl in maxi(0, left)..mini(W, left + sx) {
            k := py * W + pxl
            if depth[k] <= d {
                continue
            }
            u := (pxl - left) * S / sx
            c := atlas[kind * S * S + v * S + u]
            if c == 0 {
                continue
            }
            light := shade(c, lux, d)
            if actors[i].flash > 0.0 {
                light = mix(light, 0xffeee0, int(actors[i].flash * 204.0))
            }
            pixels[k] = u32(light)
            depth[k] = d
        }
    }
    if kind == BEACON {
        flare(x, top + sy / 4, sy / 3, 0xff752d, 80, d)
    }
    if kind == POST {
        flare(x, y, sy / 5, AQUA, 40, d)
    }
    if kind == FUSE {
        flare(x, y, sy * 4 / 5, AQUA, 68, d)
    }
    if kind == RUBBLE && actors[i].timer > 0 {
        flare(x, y, sy * 3, 0xff6515, actors[i].timer * 13, d)
    }
    if (kind == WALKER || kind == DRONE) && actors[i].timer > 0 {
        strength := 250 - mini(180, actors[i].timer * 7)
        flare(x, y, sy / 2, CORAL, strength, d)
        flare(x, y, maxi(1, sy / 7), WHITE, strength, d)
    }
}

fun spark(p: Vec, h, size: f64, c: int, hot: bool) {
    rel := minus(p, cam.p)
    d := dot(rel, cam.face)
    if d <= 0.04 || d >= FAR {
        return
    }
    scale := FOCAL / d
    x := int(f64(W) * 0.5 + dot(rel, cam.right) * scale)
    y := int(cam.horizon + (cam.eye - h) * scale)
    r := clampi(int(size * scale), 1, 32)
    if x < -r || x >= W + r || y < -r || y >= H + r {
        return
    }
    if hot {
        flare(x, y, r * 4, CORAL, 137, d)
    }
    for j in maxi(0, y - r)..mini(H, y + r + 1) {
        for i in maxi(0, x - r)..mini(W, x + r + 1) {
            k := j * W + i
            rr := (j - y) * (j - y) + (i - x) * (i - x)
            if rr > r * r || depth[k] < d {
                continue
            }
            pixels[k] = u32(hot && rr < r * r / 2 ? 0xfff1a7 : c)
        }
    }
}

fun objects() {
    for i in 0..actors.len {
        if actors[i].active {
            billboard(i)
        }
    }
    for i in 0..96 {
        if shots[i].life > 0.0 {
            spark(shots[i].p, shots[i].z, 0.082, 0xff531e, true)
        }
    }
    for i in 0..512 {
        if dust[i].remaining > 0.0 {
            spark(dust[i].p, dust[i].z, dust[i].size, dust[i].c, false)
        }
    }
}
