import "std:math"
import "std:os"

pixels: u32[W * H]
depth: f64[W * H]

struct Camera {
    p, face, right: Vec
    eye, yaw, horizon, flash, seconds: f64
    zone: int
    online: bool
}

cam: Camera
angles: int[W]
invRow: f64[H]

struct Ray {
    x, skyX: int
    v: Vec
}

fun screenshot(path: &string) -> void or string {
    data := "P6\n{W} {H}\n255\n"
    for i in 0..W * H {
        color := int(pixels[i])
        data.push(u8(red(color)))
        data.push(u8(green(color)))
        data.push(u8(blue(color)))
    }
    os.write_file(path, &data)?
    return ok
}

fun project(z, d: f64) -> int = clampi(int(cam.horizon + (cam.eye - z) * FOCAL / maxf(d, 0.001) + 0.5), 0, H)

fun skyPixel(rx, y: int) -> int = skyline[clampi(190 + y - int(cam.horizon), 0, SKYH - 1) * SKYW + rx]

fun shade(c, light: int, d: f64) -> int {
    k := clampi(light + int((cam.flash * 164.0 + 38.0) / (1.0 + d * 0.32)) - int(d * 3.1), 54, 256)
    color := c >= LIT ? c & 0xffffff : dim(c, k)
    return mix(color, 0x44354a, mini(185, int(d * 4.25)))
}

fun plane(r: Ray, z, first, last: int, ceiling: bool) {
    if first >= last {
        return
    }
    if ceiling && zones[z].sky {
        for y in first..last {
            at := y * W + r.x
            pixels[at] = u32(skyPixel(r.skyX, y))
            depth[at] = FAR
        }
        return
    }
    h := cam.eye - (ceiling ? zones[z].high : zones[z].low)
    t := ceiling ? zones[z].roof : zones[z].floor
    lux := zones[z].light + (ceiling ? -15 : 2)
    for y in first..last {
        d := clampf(h * invRow[y], 0.001, FAR)
        px := cam.p.x + d * r.v.x
        py := cam.p.y + d * r.v.y
        tx := floori(px * 64.0)
        ty := floori(py * 64.0)
        if t == WATER {
            tx += int(cam.seconds * 8.0)
            ty += int(math.sin(cam.seconds * 2.7 + px * 5.0) * 2.8)
        }
        c := tiles[t * 4096 + (ty & 63) * 64 + (tx & 63)]
        extra := 0
        if !ceiling && !foreignMap {
            // Skylight bands and shadows cast by the gantry.
            if zones[z].sky {
                stripe := frac((px + py * 0.44) * 0.20)
                if stripe < 0.105 || (stripe > 0.14 && stripe < 0.16) {
                    extra = -53
                }
                if t != WATER && extra == 0 {
                    c = mix(c, 0xffaa62, 26)
                }
            } else if zones[z].roof == LAMPS {
                extra = 33
            }
        }
        at := y * W + r.x
        pixels[at] = u32(shade(c, lux + extra, d))
        depth[at] = d
    }
}

fun wallSpan(r: Ray, first, last, mat, s, light: int, d, top, bottom: f64, offset: int = 0) {
    if first >= last {
        return
    }
    scale := 64.0 / maxf(0.01, top - bottom)
    u := s
    if foreignMap && mat >= FIRST_WAD {
        scale = 4096.0 / f64(maxi(1, texHigh[mat]))
        u = floori(f64(s) * 64.0 / f64(maxi(1, texWide[mat])))
    }
    dv := d * scale / FOCAL
    start := (top - cam.eye + f64(offset) / 64.0) * scale + (f64(first) + 0.5 - cam.horizon) * dv
    for y in first..last {
        v := floori(start + f64(y - first) * dv) & 63
        c := tiles[mat * 4096 + v * 64 + (u & 63)]
        if mat == CORE && cam.online && c >= LIT {
            c = LIT + 0x71ffd0
        }
        occlusion := maxi(0, v - 52) * 4 + maxi(0, 7 - v) * 4
        at := y * W + r.x
        pixels[at] = u32(shade(c, light - occlusion, d))
        depth[at] = d
    }
}

// Near-to-far portal traversal. The open vertical interval shrinks at every
// sill, lintel and moving door; sprite fragments use the same depth buffer.
fun column(r: Ray) {
    z := cam.zone
    lo := 0
    hi := H
    near := -0.000001
    for _ in 0..96 {
        if lo >= hi {
            return
        }
        hit := trace(cam.p, r.v, z, near, FAR)
        i := hit.id
        if i < 0 {
            break
        }
        walls[i].seen = true
        d := maxf(hit.d, 0.0001)
        low := zones[z].low
        high := zones[z].high
        other := adjacent(i, z)
        front := walls[i].front == z
        s := int((front ? hit.u : 1.0 - hit.u) * walls[i].len * 64.0) + (front ? walls[i].offsetF : walls[i].offsetB)
        mat := front ? walls[i].matF : walls[i].matB
        yOffset := front ? walls[i].vertF : walls[i].vertB
        lux := zones[z].light + (absf(walls[i].v.x) > absf(walls[i].v.y) ? -26 : 4)
        top := clampi(project(high, d), lo, hi)
        base := clampi(project(low, d), top, hi)
        plane(r, z, lo, top, true)
        plane(r, z, base, hi, false)
        lo = top
        hi = base
        if other < 0 {
            if mat == CLIFF {
                cap := clampi(project(low + 0.69, d), lo, hi)
                for y in lo..cap {
                    pixels[y * W + r.x] = u32(skyPixel(r.skyX, y))
                    depth[y * W + r.x] = d
                }
                lo = cap
                high = low + 0.69
            }
            wallSpan(r, lo, hi, mat, s, lux, d, high, low, yOffset)
            return
        }
        otherTop := zones[other].high
        otherLow := zones[other].low
        if otherTop < high && !(zones[other].sky && zones[z].sky) {
            cut := clampi(project(otherTop, d), lo, hi)
            anchor := zones[other].tag > 0 ? otherTop + zones[other].stop - otherLow : high
            wallSpan(r, lo, cut, front ? walls[i].upperF : walls[i].upperB, s, lux, d, anchor, otherTop, yOffset)
            lo = cut
        }
        if otherLow > low {
            cut := clampi(project(otherLow, d), lo, hi)
            wallSpan(r, cut, hi, front ? walls[i].lowerF : walls[i].lowerB, s, lux, d, otherLow, low, yOffset)
            hi = cut
        }
        near = hit.d + 0.0000001
        z = other
    }
    for y in lo..hi {
        at := y * W + r.x
        pixels[at] = u32(skyPixel(r.skyX, y))
        depth[at] = FAR
    }
}

fun renderWorld() {
    if foreignMap && leafZone.len > 0 {
        z := bspLocate(cam.p)
        if z >= 0 && zones[z].head >= 0 {
            cam.zone = z
        }
    }
    cam.face = dir(cam.yaw)
    cam.right = perp(cam.face)
    if cam.zone < 0 {
        return
    }
    for y in 0..H {
        row := f64(y) + 0.5 - cam.horizon
        invRow[y] = absf(row) < 0.000001 ? FAR : FOCAL / row
    }
    start := int(wrapAngle(cam.yaw) * f64(SKYW) / TAU) + SKYW
    for x in 0..W {
        slope := (f64(x) + 0.5 - f64(W) * 0.5) / FOCAL
        skyX := (start + angles[x]) % SKYW
        column(Ray{x, skyX, plus(cam.face, mul(cam.right, slope))})
    }
}

fun initRenderer() {
    makeMaterials()
    for x in 0..W {
        slope := (f64(x) + 0.5 - f64(W) * 0.5) / FOCAL
        angles[x] = int(math.atan2(slope, 1.0) * f64(SKYW) / TAU)
    }
}
