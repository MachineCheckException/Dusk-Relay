// Pixel primitives shared by the interface, weapon and billboard atlas.
const WHITE = 0xfff0cf
const GOLD = 0xffad43
const AQUA = 0x58f3e5
const CORAL = 0xff5d3b
const BLACK = 0x0b121a
const INK = 0x141d27
const MUTED = 0x97aaa9
const S = 80
atlas: int[S * S * 24]
painting: int
glyph: int[128]

fun px(x, y, c: int) {
    if painting != 0 {
        if x >= 0 && x < S && y >= 0 && y < S {
            atlas[painting * S * S + y * S + x] = c
        }
    } else if x >= 0 && x < W && y >= 0 && y < H {
        pixels[y * W + x] = u32(c & 0xffffff)
    }
}

fun rect(x, y, w, h, c: int) {
    limit := painting == 0 ? W : S
    bottom := painting == 0 ? H : S
    for j in maxi(0, y)..mini(bottom, y + h) {
        for i in maxi(0, x)..mini(limit, x + w) {
            px(i, j, c)
        }
    }
}

fun fadeRect(x, y, w, h, c, alpha: int) {
    for j in maxi(0, y)..mini(H, y + h) {
        for i in maxi(0, x)..mini(W, x + w) {
            k := j * W + i
            pixels[k] = u32(mix(int(pixels[k]), c, alpha))
        }
    }
}

fun line(x1, y1, x2, y2, c: int) {
    dx := x2 - x1
    dy := y2 - y1
    n := maxi(absi(dx), absi(dy))
    if n == 0 {
        px(x1, y1, c)
        return
    }
    for i in 0..n + 1 {
        px(x1 + dx * i / n, y1 + dy * i / n, c)
    }
}

fun disc(x, y, r, c: int) {
    for j in -r..r + 1 {
        for i in -r..r + 1 {
            if i * i + j * j <= r * r {
                px(x + i, y + j, c)
            }
        }
    }
}

fun box(x, y, w, h, cut, c: int) {
    for j in 0..h {
        dx := maxi(0, cut - mini(j, h - 1 - j))
        rect(x + dx, y + j, w - 2 * dx, 1, c)
    }
}

fun trapezoid(x1, x2, y1, x3, x4, y2, c: int) {
    n := maxi(1, y2 - y1)
    for i in 0..y2 - y1 + 1 {
        left := x1 + (x3 - x1) * i / n
        right := x2 + (x4 - x2) * i / n
        rect(left, y1 + i, right - left + 1, 1, c)
    }
}

fun letter(k, a, b, c, d, e, f, g: int) {
    glyph[k] = (a << 30) | (b << 25) | (c << 20) | (d << 15) | (e << 10) | (f << 5) | g
}

fun font() {
    letter('A', 14, 17, 17, 31, 17, 17, 17)
    letter('B', 30, 17, 17, 30, 17, 17, 30)
    letter('C', 15, 16, 16, 16, 16, 16, 15)
    letter('D', 30, 17, 17, 17, 17, 17, 30)
    letter('E', 31, 16, 16, 30, 16, 16, 31)
    letter('F', 31, 16, 16, 30, 16, 16, 16)
    letter('G', 15, 16, 16, 23, 17, 17, 15)
    letter('H', 17, 17, 17, 31, 17, 17, 17)
    letter('I', 14, 4, 4, 4, 4, 4, 14)
    letter('J', 7, 2, 2, 2, 2, 18, 12)
    letter('K', 17, 18, 20, 24, 20, 18, 17)
    letter('L', 16, 16, 16, 16, 16, 16, 31)
    letter('M', 17, 27, 21, 21, 17, 17, 17)
    letter('N', 17, 25, 25, 21, 19, 19, 17)
    letter('O', 14, 17, 17, 17, 17, 17, 14)
    letter('P', 30, 17, 17, 30, 16, 16, 16)
    letter('Q', 14, 17, 17, 17, 21, 18, 13)
    letter('R', 30, 17, 17, 30, 20, 18, 17)
    letter('S', 15, 16, 16, 14, 1, 1, 30)
    letter('T', 31, 4, 4, 4, 4, 4, 4)
    letter('U', 17, 17, 17, 17, 17, 17, 14)
    letter('V', 17, 17, 17, 17, 17, 10, 4)
    letter('W', 17, 17, 17, 21, 21, 21, 10)
    letter('X', 17, 17, 10, 4, 10, 17, 17)
    letter('Y', 17, 17, 10, 4, 4, 4, 4)
    letter('Z', 31, 1, 2, 4, 8, 16, 31)
    letter('0', 14, 17, 19, 21, 25, 17, 14)
    letter('1', 4, 12, 4, 4, 4, 4, 14)
    letter('2', 30, 1, 1, 14, 16, 16, 31)
    letter('3', 30, 1, 1, 14, 1, 1, 30)
    letter('4', 2, 6, 10, 18, 31, 2, 2)
    letter('5', 31, 16, 16, 30, 1, 1, 30)
    letter('6', 14, 16, 16, 30, 17, 17, 14)
    letter('7', 31, 1, 2, 4, 8, 8, 8)
    letter('8', 14, 17, 17, 14, 17, 17, 14)
    letter('9', 14, 17, 17, 15, 1, 1, 14)
    letter('+', 0, 4, 4, 31, 4, 4, 0)
    letter('-', 0, 0, 0, 31, 0, 0, 0)
    letter('.', 0, 0, 0, 0, 0, 6, 6)
    letter('/', 1, 1, 2, 4, 8, 16, 16)
    letter(':', 0, 6, 6, 0, 6, 6, 0)
    letter('[', 14, 8, 8, 8, 8, 8, 14)
    letter(']', 14, 2, 2, 2, 2, 2, 14)
    letter('>', 16, 8, 4, 2, 4, 8, 16)
    letter('<', 1, 2, 4, 8, 4, 2, 1)
    letter('!', 4, 4, 4, 4, 4, 0, 4)
    letter('%', 17, 2, 2, 4, 8, 8, 17)
    letter('?', 14, 17, 1, 2, 4, 0, 4)
}

fun label(x, y: int, msg: &string, color: int, scale: int = 1) {
    for n in 0..msg.len {
        ch := int(msg[n])
        if ch > 127 || ch == 32 {
            continue
        }
        bits := glyph[ch]
        for j in 0..7 {
            for i in 0..5 {
                if ((bits >> (34 - j * 5 - i)) & 1) != 0 {
                    rect(x + (n * 6 + i) * scale, y + j * scale, scale, scale, color)
                }
            }
        }
    }
}

fun centered(x, y: int, msg: &string, color: int, scale: int = 1) {
    label(x - (msg.len * 6 - 1) * scale / 2, y, msg, color, scale)
}
