const METAL = 0x4c626b
const EDGE = 0x9ca49a
const RUST = 0xb04725
const ORANGE = 0xf78531
const GLOW = LIT + 0xff4420
const LIGHT = LIT + 0xffdf8e

fun droneArt() {
    // Lift pods and their exposed hydraulic lines.
    for side in 0..2 {
        s := side == 0 ? -1 : 1
        x := 40 + 26 * s
        line(x, 34, x + 6 * s, 8, BLACK)
        rect(x + 6 * s - 1, 8, 3, 3, GLOW)
        line(x, 44, x - 5 * s, 60, BLACK)
        line(x - 5 * s, 60, 40, 47, BLACK)
        box(x - 8, 20, 16, 30, 4, BLACK)
        box(x - 5, 21, 10, 20, 2, METAL)
        box(x - 7, 25, 14, 12, 2, ORANGE)
        rect(x - 6, 26, 12, 2, 0xffcf78)
        rect(x - 6, 35, 12, 3, RUST)
        for i in 0..3 {
            rect(x - 5, 40 + i * 3, 10, 1, EDGE)
        }
        rect(x - 4, 50, 8, 3, GLOW)
        trapezoid(x - 3, x + 3, 53, x, x, 64, LIGHT)
    }
    box(18, 25, 44, 28, 8, BLACK)
    box(20, 27, 40, 24, 7, METAL)
    trapezoid(26, 53, 21, 18, 61, 34, BLACK)
    trapezoid(28, 51, 23, 20, 59, 32, ORANGE)
    rect(28, 23, 24, 2, 0xffc777)
    trapezoid(33, 46, 24, 30, 49, 32, RUST)
    rect(37, 23, 5, 8, 0xffb453)
    box(26, 34, 28, 22, 6, BLACK)
    box(28, 35, 24, 18, 5, 0x762522)
    box(31, 36, 18, 14, 5, GLOW)
    box(34, 37, 12, 9, 3, LIGHT)
    rect(36, 38, 5, 4, LIT + 0xffffff)
    rect(33, 55, 14, 4, BLACK)
    for i in 0..3 {
        rect(34 + i * 4, 55, 2, 3, EDGE)
    }
    for i in 0..2 {
        x := 24 + i * 31
        rect(x, 41, 2, 3, GLOW)
        line(x, 46, x, 53, BLACK)
        line(x, 53, x - 3 + i * 6, 59, METAL)
    }
}

fun walkerArt() {
    box(24, 16, 32, 37, 6, BLACK)
    box(26, 16, 28, 30, 5, METAL)
    box(22, 39, 36, 14, 4, BLACK)
    rect(27, 42, 26, 5, METAL)
    for k in 0..5 {
        rect(29 + k * 4, 43, 2, 3, BLACK)
    }
    for j in 0..2 {
        x := 26 + j * 28
        box(x - 8, 49, 16, 23, 4, BLACK)
        rect(x - 4, 51, 8, 18, METAL)
        box(x - 9, 56, 18, 16, 3, BLACK)
        box(x - 7, 56, 14, 13, 3, RUST)
        rect(x - 6, 58, 12, 4, ORANGE)
        rect(x - 5, 58, 10, 1, 0xffc163)
        box(x - 11, 69, 22, 9, 2, BLACK)
        rect(x - 8, 70, 16, 3, METAL)
        rect(x - 6, 70, 8, 1, EDGE)
        x = 14 + j * 52
        box(x - 11, 17, 22, 23, 5, BLACK)
        box(x - 9, 19, 18, 16, 3, RUST)
        box(x - 9, 19, 18, 9, 3, ORANGE)
        rect(x - 6, 19, 12, 2, 0xffc17b)
        rect(x - 4, 30, 8, 2, INK)
        box(x - 10, 35, 20, 23, 5, BLACK)
        box(x - 8, 36, 16, 20, 4, METAL)
        disc(x, 46, 7, INK)
        disc(x, 46, 5, BLACK)
        disc(x, 46, 3, GLOW)
        disc(x, 46, 1, LIGHT)
    }
    box(28, 5, 24, 20, 6, BLACK)
    box(30, 7, 20, 16, 5, 0x899490)
    box(29, 12, 22, 10, 3, BLACK)
    rect(32, 14, 16, 4, GLOW)
    rect(36, 15, 8, 2, LIGHT)
    box(24, 23, 32, 17, 4, RUST)
    trapezoid(24, 55, 23, 31, 48, 31, ORANGE)
    rect(25, 23, 30, 2, 0xffbc6d)
    rect(31, 32, 18, 6, BLACK)
    for i in 0..4 {
        rect(33 + i * 4, 33, 2, 4, EDGE)
    }
}

fun drumArt() {
    box(14, 5, 52, 73, 6, BLACK)
    box(17, 7, 46, 68, 4, 0x8c3424)
    rect(21, 8, 26, 64, 0xd55927)
    rect(26, 8, 6, 64, 0xee7831)
    for i in 0..3 {
        y := 10 + i * 28
        rect(14, y, 52, 8, INK)
        rect(16, y, 48, 4, METAL)
        rect(19, y, 31, 1, EDGE)
    }
    for j in 0..20 {
        n := mini(j, 19 - j)
        rect(39 - n, 27 + j, 2 + n * 2, 1, GOLD)
    }
    rect(38, 32, 4, 7, BLACK)
    rect(38, 41, 4, 2, BLACK)
    rect(20, 55, 40, 3, GLOW)
}

fun kitArt(k: int) {
    if k == FUSE {
        box(21, 5, 38, 69, 6, BLACK)
        box(24, 7, 32, 64, 5, METAL)
        rect(26, 14, 28, 48, INK)
        rect(29, 16, 22, 44, LIT + 0x159597)
        rect(36, 16, 8, 44, LIT + AQUA)
        rect(31, 17, 3, 42, LIT + WHITE)
        for i in 0..2 {
            y := i * 50 + 11
            rect(20, y, 40, 6, BLACK)
            rect(23, y, 34, 3, EDGE)
        }
        rect(29, 3, 6, 6, GOLD)
        rect(45, 3, 6, 6, GOLD)
        return
    }
    if k == SCATTER {
        box(3, 28, 72, 23, 4, BLACK)
        rect(5, 31, 69, 5, EDGE)
        rect(8, 37, 66, 5, METAL)
        rect(38, 32, 23, 14, ORANGE)
        trapezoid(46, 58, 43, 52, 67, 61, BLACK)
        rect(13, 40, 18, 8, RUST)
        for j in 0..4 {
            rect(15 + j * 4, 40, 2, 8, GOLD)
        }
        return
    }
    c := k == MED ? CORAL : k == SHIELD ? AQUA : k == AMMO ? GOLD : ORANGE
    box(9, 24, 62, 47, 6, BLACK)
    box(12, 26, 56, 42, 4, METAL)
    rect(14, 28, 52, 6, EDGE)
    rect(11, 37, 58, 5, BLACK)
    rect(14, 39, 52, 2, LIT + c)
    rect(19, 31, 5, 29, INK)
    rect(56, 31, 5, 29, INK)
    box(26, 34, 28, 28, 4, BLACK)
    if k == MED {
        rect(36, 38, 8, 20, LIT + c)
        rect(30, 44, 20, 8, LIT + c)
    } else if k == SHIELD {
        rect(31, 38, 18, 10, LIT + c)
        trapezoid(31, 48, 48, 39, 40, 57, LIT + c)
    } else {
        for j in 0..3 {
            box(31 + j * 7, 39, 5, 14, 1, LIT + c)
            rect(31 + j * 7, 54, 5, 3, c)
        }
    }
}

fun makeSprites() {
    painting = DRONE
    droneArt()
    painting = WALKER
    walkerArt()
    painting = BARREL
    drumArt()
    for i in AMMO..FUSE + 1 {
        painting = i
        kitArt(i)
    }
    painting = BEACON
    box(30, 68, 20, 12, 2, BLACK)
    rect(35, 21, 10, 52, INK)
    rect(36, 23, 2, 45, EDGE)
    box(32, 5, 16, 32, 4, BLACK)
    rect(35, 10, 10, 22, LIT + ORANGE)
    rect(37, 11, 6, 20, LIGHT)
    rect(31, 22, 18, 2, INK)
    painting = POST
    rect(36, 0, 8, 80, BLACK)
    rect(38, 7, 4, 66, LIT + AQUA)
    painting = RUBBLE
    for i in 0..12 {
        x := hashNoise(i, 42) % 57 + 5
        y := 49 + hashNoise(i, 19) % 18
        box(x, y, 13, 10, 2, BLACK)
        rect(x + 1, y + 1, 9, 4, i % 2 == 0 ? METAL : RUST)
        if i % 4 == 0 {
            rect(x + 4, y + 2, 3, 2, GLOW)
        }
    }
    painting = 0
}
