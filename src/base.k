import "std:math"

const W = 480
const H = 270
const FOCAL = 248.0
const STEP = 1.0 / 70.0
const TAU = 6.283185307179586
const PI = 3.141592653589793
const FAR = 72.0

struct Vec {
    x, y: f64
}

fun vec(x, y: f64) -> Vec = Vec{x, y}

fun plus(a, b: Vec) -> Vec = vec(a.x + b.x, a.y + b.y)

fun minus(a, b: Vec) -> Vec = vec(a.x - b.x, a.y - b.y)

fun mul(a: Vec, t: f64) -> Vec = vec(a.x * t, a.y * t)

fun dot(a, b: Vec) -> f64 = a.x * b.x + a.y * b.y

fun cross(a, b: Vec) -> f64 = a.x * b.y - a.y * b.x

fun length(a: Vec) -> f64 = math.sqrt(dot(a, a))

fun dist(a, b: Vec) -> f64 = length(minus(a, b))

fun unit(a: Vec) -> Vec = mul(a, 1.0 / maxf(0.000001, length(a)))

fun dir(a: f64) -> Vec = vec(math.cos(a), math.sin(a))

fun perp(v: Vec) -> Vec = vec(-v.y, v.x)

fun angle(v: Vec) -> f64 = math.atan2(v.y, v.x)

fun wrapAngle(a: f64) -> f64 = a - TAU * math.floor((a + PI) / TAU)

fun mini(a, b: int) -> int = a < b ? a : b

fun maxi(a, b: int) -> int = a > b ? a : b

fun clampi(v, lo, hi: int) -> int = mini(hi, maxi(lo, v))

fun minf(a, b: f64) -> f64 = a < b ? a : b

fun maxf(a, b: f64) -> f64 = a > b ? a : b

fun clampf(v, lo, hi: f64) -> f64 = minf(hi, maxf(lo, v))

fun absf(v: f64) -> f64 = v < 0.0 ? -v : v

fun absi(v: int) -> int = v < 0 ? -v : v

fun floori(v: f64) -> int = int(math.floor(v))

fun lerp(a, b, f: f64) -> f64 = a + (b - a) * f

fun approach(a, b, s: f64) -> f64 = a < b ? minf(b, a + s) : maxf(b, a - s)

fun frac(v: f64) -> f64 = v - math.floor(v)

rng: int

fun random01() -> f64 {
    rng = (rng * 1664525 + 1013904223) & 0xffffffff
    return f64(rng) / 4294967296.0
}

fun hashNoise(x, y: int) -> int {
    k := ((x * 12582917) ^ (y * 4256249)) & 0x7fffffff
    k = ((k ^ (k >> 15)) * 16807) & 0x7fffffff
    return (k ^ (k >> 10)) & 255
}

fun rgb(r, g, b: int) -> int = (clampi(r, 0, 255) << 16) | (clampi(g, 0, 255) << 8) | clampi(b, 0, 255)

fun red(c: int) -> int = (c >> 16) & 255

fun green(c: int) -> int = (c >> 8) & 255

fun blue(c: int) -> int = c & 255

fun tint(c, d: int) -> int = rgb(red(c) + d, green(c) + d, blue(c) + d)

fun mix(a, b, t: int) -> int {
    u := 256 - t
    return ((((a & 0xff00ff) * u + (b & 0xff00ff) * t) >> 8) & 0xff00ff) |
    ((((a & 0x00ff00) * u + (b & 0x00ff00) * t) >> 8) & 0x00ff00)
}

fun dim(c, l: int) -> int = (((c & 0xff00ff) * l >> 8) & 0xff00ff) | (((c & 0xff00) * l >> 8) & 0xff00)

const WALL = 0
const TEAL = 1
const RIB = 2
const BOX = 3
const PIPE = 4
const NINE = 5
const CORE = 6
const DOOR = 7
const LOCK = 8
const EXIT = 9
const VENT = 10
const CLIFF = 11
const RIM = 12
const STEEL = 13
const STONE = 14
const GRATE = 15
const WATER = 16
const STRIPE = 17
const ROOF = 18
const LAMPS = 19
const FIRST_WAD = 20
const MAX_TEX = 384

struct Sector {
    low, high, stop: f64
    floor, roof, light, tag, head: int
    sky, opening, seen: bool
}

struct Wall {
    p, v: Vec
    len: f64
    front, back, nextF, nextB: int
    matF, matB, offsetF, offsetB, action, flags: int
    upperF, upperB, lowerF, lowerB, vertF, vertB: int
    seen: bool
}

struct Spawn {
    p: Vec
    kind, degrees: int
}

struct RowEdge {
    edge, next: int
}

zones: list[Sector]
walls: list[Wall]
spawns: list[Spawn]
rows: int[1025]
rowEdges: list[RowEdge]
foreignMap: bool
spawnPoint: Vec
spawnAngle: f64
palette: int[256]
tiles: int[MAX_TEX * 4096]
texWide: int[MAX_TEX]
texHigh: int[MAX_TEX]

fun adjacent(i, z: int) -> int = walls[i].front == z ? walls[i].back : walls[i].front

fun nextEdge(i, z: int) -> int = walls[i].front == z ? walls[i].nextF : walls[i].nextB

// A horizontal half-line selects the side immediately to the left of the
// nearest crossing. Half-open y intervals count a shared vertex only once.
fun locate(p: Vec) -> int {
    row := floori(p.y) + 512
    if row < 0 || row >= 1025 {
        return -1
    }
    result := -1
    best := 99999.0
    link := rows[row]
    for link >= 0 {
        i := rowEdges[link].edge
        link = rowEdges[link].next
        a := walls[i].p
        d := walls[i].v
        if (p.y < a.y) == (p.y < a.y + d.y) {
            continue
        }
        hit := a.x + (p.y - a.y) * d.x / d.y
        if hit > p.x && hit < best {
            result = d.y > 0.0 ? walls[i].front : walls[i].back
            best = hit
        }
    }
    return result
}

fun distanceToLine(p: Vec, i: int) -> f64 {
    a := walls[i].p
    d := walls[i].v
    f := clampf(dot(minus(p, a), d) / dot(d, d), 0.0, 1.0)
    return dist(p, plus(a, mul(d, f)))
}

struct Crossing {
    d, u: f64
    id: int
}

fun trace(p, v: Vec, z: int, near, limit: f64) -> Crossing {
    best := Crossing{limit, 0.0, -1}
    i := zones[z].head
    for i >= 0 {
        d := walls[i].v
        denom := cross(v, d)
        if absf(denom) > 0.0000001 {
            r := minus(walls[i].p, p)
            t := cross(r, d) / denom
            if t > near && t < best.d {
                u := cross(r, v) / denom
                if u >= -0.00000001 && u <= 1.00000001 {
                    best = Crossing{t, u, i}
                }
            }
        }
        i = nextEdge(i, z)
    }
    return best
}
