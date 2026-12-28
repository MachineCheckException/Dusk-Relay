// Original, tileable pixel materials. The high byte marks self-lit pixels.
import "std:math"

const LIT = 0x1000000
const SKYW = 1536
const SKYH = 320
skyline: int[SKYW * SKYH]

fun inBox(x, y, l, t, r, b: int) -> bool = x >= l && x <= r && y >= t && y <= b

fun rivet(x, y: int) -> int {
    if x == 0 && y == 0 {
        return 0x97aaa1
    }
    return y > 0 ? 0x1b2428 : 0x48545a
}

fun caution(x, y: int) -> int = ((x + y + 64) & 15) < 8 ? 0xf3a235 : 0x28282a

fun grill(x, y: int) -> int {
    if (y & 3) == 0 {
        return 0x101c23
    }
    if (y & 3) == 1 {
        return 0x43575c
    }
    return (x & 7) == 1 ? 0x344c50 : 0x1c2a32
}

fun plate(x, y, c: int) -> int {
    if x == 0 || y == 0 {
        return 0x121e26
    }
    if x == 1 || y == 1 {
        return tint(c, 32)
    }
    if x == 63 || y == 63 {
        return tint(c, -26)
    }
    if (x == 3 || x == 60) && (y == 3 || y == 60) {
        return 0x18272b
    }
    return c
}

fun material(t, x, y: int) -> int {
    u := mini(x, 63 - x)
    v := mini(y, 63 - y)
    a := x & 15
    b := y & 15
    n := hashNoise(x, y)
    switch t {
    case STEEL, STRIPE, STONE, ROOF, LAMPS:
        c := t == STONE ? 0x8c8173 : t == ROOF || t == LAMPS ? 0x445159 : 0x647075
        if t == STRIPE {
            c = 0x7d7e74
            if u >= 4 && u < 7 {
                return n < 34 ? 0x736c5c : 0xecad55
            }
            if v < 1 {
                return 0x433d38
            }
            if v < 3 {
                return 0x8c887f
            }
        }
        if t == LAMPS {
            if u >= 12 && v > 17 {
                if u < 14 || v < 20 {
                    return 0x111f2a
                }
                if u < 16 || v < 23 || (x & 15) == 0 {
                    return 0x718387
                }
                return LIT + 0xffe6af
            }
        }
        if t == STONE {
            if x == 0 || y == 0 {
                return 0x494a48
            }
            if x == 1 || y == 1 {
                return 0xa39a84
            }
            if (n & 31) == 7 {
                return 0x6f7067
            }
            return tint(c, hashNoise(x / 9, y / 11) % 8 - 4)
        }
        if u < 2 || v < 2 {
            return u == 0 || v == 0 ? 0x233136 : 0x4b5553
        }
        if u + v < 13 {
            return u + v == 12 ? 0x99a6a2 : 0x34454b
        }
        if absi(u - 7) < 2 && absi(v - 7) < 2 {
            return rivet(u - 7, v - 7)
        }
        if u == 11 && v > 21 {
            return 0x444c4c
        }
        return plate(x, y, c)
    case GRATE:
        if u < 3 || v < 3 || absi(x - 32) < 2 {
            return plate(x, y, 0x596366)
        }
        if (x & 3) == 0 {
            return 0x607171
        }
        if (y & 7) == 0 {
            return 0x4d5754
        }
        if (x & 3) == 1 {
            return 0x364448
        }
        return 0x14252c
    case WATER:
        wave := math.sin(f64(y) * 0.49 + math.sin(f64(x) * 0.196) * 1.6) + math.sin(f64(x + y) * 0.294)
        return wave > 1.82 ? LIT + 0x71dacc : tint(0x196068, int(wave * 14.0))
    case RIM, CLIFF:
        if y < 5 {
            return y == 0 ? 0xd5c1a0 : 0x37484e
        }
        if y < 10 {
            return t == RIM ? 0xd99437 : 0x182b33
        }
        if y > 54 {
            return grill(x, y)
        }
        if u < 4 {
            return 0x182e36
        }
        if y == 15 {
            return 0x93917d
        }
        return plate(x, y, 0x5b6869)
    case BOX:
        c := 0xab512c
        if u < 4 || v < 4 {
            return plate(x, y, 0x393e3d)
        }
        if u == 4 || v == 4 || u + v < 15 {
            return 0xec9341
        }
        if v < 8 || u < 8 || absi(u - v) < 3 {
            return absi(u - v) == 2 ? 0xd98b41 : 0x824424
        }
        if inBox(x, y, 13, 13, 29, 25) {
            if y < 16 {
                return 0x342e2d
            }
            if y > 18 && y < 23 && x > 14 && x < 27 && (x % 3) == 1 {
                return 0x4e3430
            }
            return 0xe7d59e
        }
        if inBox(x, y, 34, 40, 49, 47) {
            return caution(x, y)
        }
        return tint(c, -(x % 5 == 1 ? 12 : 0))
    case RIB:
        if u < 4 {
            return 0x101b23
        }
        if u < 8 || u == 17 {
            return 0x677577
        }
        if u <= 12 {
            return 0x25363d
        }
        if v < 6 || (y >= 43 && y < 49) {
            return 0x354347
        }
        if u > 23 && y >= 10 && y < 35 {
            return u == 24 ? 0x85918a : LIT + 0xffc36c
        }
        if y >= 49 && y <= 54 {
            return caution(x, y)
        }
        if v < 9 {
            return 0x97a09a
        }
        return 0x46525b
    case PIPE:
        if v < 6 {
            return grill(x, y)
        }
        if a < 2 || a > 13 {
            return 0x182631
        }
        if y == 15 || y == 48 || y == 43 || y == 10 {
            return 0x142633
        }
        if (y > 10 && y < 15) || (y > 43 && y < 48) {
            return a < 6 ? 0x7f8882 : 0x404c53
        }
        c := x < 16 || x >= 48 ? 0x995032 : 0x506469
        return tint(c, 24 - absi(a - 6) * 7)
    case DOOR, LOCK, EXIT:
        c := t == LOCK ? 0x24b8c0 : t == EXIT ? 0x61d77e : 0xf09331
        if u < 3 {
            return 0x132229
        }
        if u < 8 {
            return y > 7 && y < 54 ? caution(x, y) : 0x3e474b
        }
        if v < 5 {
            return 0x334149
        }
        if v < 8 {
            return 0x131f25
        }
        if v < 11 {
            return c + LIT
        }
        if u >= 30 {
            return 0x172229
        }
        if u == 29 || u == 9 {
            return 0x859390
        }
        if inBox(x, y, 21, 24, 42, 39) {
            if u < 23 || v < 26 {
                return 0x17282d
            }
            if v < 28 {
                return c + LIT
            }
            if u < 27 && absi(y - 32) <= 2 {
                return c + LIT
            }
            return 0x283c41
        }
        if (y & 7) == 1 {
            return 0x364449
        }
        return plate(x, y, 0x647177)
    case VENT:
        if u < 7 || v < 8 {
            return plate(x, y, 0x586365)
        }
        if x > 48 && y == 11 {
            return LIT + 0xff7c28
        }
        return grill(x, y)
    case CORE:
        if u < 5 || v < 6 {
            return plate(x, y, 0x36494f)
        }
        if v < 10 {
            return caution(x, y)
        }
        if u < 9 {
            return LIT + 0xff7138
        }
        if y > 44 {
            return grill(x, y)
        }
        if u > 11 && v > 15 {
            rr := (x - 32) * (x - 32) + (y - 30) * (y - 30)
            if rr < 90 || (rr > 120 && rr < 164) {
                return LIT + 0xff7632
            }
            if y > 41 && x % 4 == 0 {
                return LIT + 0xffdba5
            }
            return 0x101f29
        }
        return 0xb54b23
    }
    // Painted pressure panels, stamped number plates and recessed fixtures.
    c := t == TEAL ? 0x246574 : t == NINE ? 0xb95530 : 0x627075
    if u < 3 {
        return u == 2 ? 0x758588 : 0x21363c
    }
    if v < 5 {
        return y == 4 || y == 59 ? 0x88978d : 0x202c33
    }
    if y > 51 {
        return y == 53 ? 0x121e25 : 0x364751
    }
    if y < 12 && u > 9 {
        if u < 12 || y <= 6 || y == 11 {
            return 0x17242a
        }
        return t == TEAL ? LIT + 0x87f6e8 : grill(x, y)
    }
    if t == NINE && y > 15 && y < 45 {
        if inBox(x, y, 10, 17, 28, 43) && !(x >= 15 && x <= 23 && y >= 21 && y <= 39) {
            return 0xffe4b7
        }
        if inBox(x, y, 34, 17, 52, 43) && !(x >= 39 && x <= 47 && y >= 21 && y <= 28) && !(x < 48 && y > 32 && y < 40) {
            return 0xffe4b7
        }
    }
    if t == TEAL && y > 36 && y < 42 {
        return y == 37 ? 0xe0cfa6 : 0x174854
    }
    if y == 48 || u == 6 || (y == 14 && u > 6) {
        return tint(c, -32)
    }
    if u == 7 || y == 49 {
        return tint(c, 27)
    }
    if absi(u - 10) <= 1 && absi(v - 18) <= 1 {
        return rivet(u - 10, v - 18)
    }
    if t == WALL && u >= 21 && y > 39 && y < 45 {
        return grill(x, y)
    }
    if n < 6 {
        return tint(c, 19)
    }
    return c
}

fun noiseCurve(x, scale, seed: int) -> int {
    p := (x + SKYW) % SKYW
    a := hashNoise(p / scale, seed)
    b := hashNoise(((p / scale + 1) * scale % SKYW) / scale, seed)
    return (a * (scale - p % scale) + b * (p % scale)) / scale
}

fun makeSky() {
    for x in 0..SKYW {
        dx := mini(absi(x - 55), SKYW - absi(x - 55))
        horizon := 132 + noiseCurve(x, 96, 7) / 9 + noiseCurve(x, 24, 2) / 9 + noiseCurve(x, 6, 6) / 24
        middle := 146 + noiseCurve(x, 48, 3) / 9 + noiseCurve(x, 12, 56) / 11 + noiseCurve(x, 3, 4) / 32
        near := 178 + noiseCurve(x, 64, 5) / 8 + noiseCurve(x, 12, 18) / 14
        for y in 0..SKYH {
            c := mix(0x342b54, 0xc45c66, clampi((y - 28) * 3, 0, 256))
            c = mix(c, 0xffb458, clampi((y - 81) * 3, 0, 256))
            sun := dx * dx + (y - 119) * (y - 119)
            if sun < 8400 {
                c = mix(c, 0xffb14d, 150 - sun / 56)
            }
            if sun < 1660 {
                c = sun < 1521 ? 0xffedac : 0xffc16b
            }
            clouds := noiseCurve(x, 96, y / 8) + noiseCurve(x, 24, y / 3) + noiseCurve(x, 6, y) / 3
            if clouds > 415 && y < 158 {
                c = mix(c, 0x643557, sun < 1660 ? 38 : 89)
            }
            if y >= horizon {
                c = 0xb4514b
            }
            if y >= middle {
                c = 0x803e48
            }
            if y >= near {
                c = 0x412f41
            }
            skyline[y * SKYW + x] = c
        }
    }
    // Suspended power lines and distant communication masts.
    for i in 0..16 {
        cx := i * 96 + 22
        top := 96 + hashNoise(i, 66) % 58
        for x in cx - 16..cx + 17 {
            u := absi(x - cx)
            for y in top..225 {
                a := y - top
                if u <= 1 || (a > 13 && a < 16) || (a > 22 && a < 25 && u <= 11) ||
                (a >= 28 && u == 2 + (a - 28) / 8) || (a > 36 && u <= (a - 32) / 8 && ((y + x) % 9) == 0) {
                    skyline[y * SKYW + x] = 0x412f41
                }
            }
        }
        skyline[(top - 1) * SKYW + cx] = 0xffdf77
        next := 96 + hashNoise((i + 1) % 16, 66) % 58
        for d in 0..96 {
            f := f64(d) / 96.0
            y := int(lerp(f64(top), f64(next), f) + 14.0 + 62.0 * f * (1.0 - f))
            x := (cx + d) % SKYW
            skyline[y * SKYW + x] = 0x563441
            skyline[(y + 9) * SKYW + x] = 0x563441
        }
    }
}

fun makeMaterials() {
    for t in 0..FIRST_WAD {
        for y in 0..64 {
            for x in 0..64 {
                c := material(t, x, y)
                grain := hashNoise(x + t * 99, y) % 13 - 6
                age := hashNoise(x / 2, y / 11 + t) % 9 - 4
                tiles[t * 4096 + y * 64 + x] = c >= LIT ? c : tint(c, grain + age)
            }
        }
    }
    makeSky()
}
