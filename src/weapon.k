import "std:math"

// Near-field art uses a separate projection so the weapon is legible even
// in the darkest rooms. The local origin is the far end of the upper rail.
fun sleeve(x, y: int) {
    trapezoid(x - 15, x + 5, y, x - 108, x - 41, y + 72, BLACK)
    trapezoid(x - 17, x + 3, y + 4, x - 101, x - 46, y + 72, 0x29323a)
    trapezoid(x - 26, x - 1, y + 14, x - 102, x - 58, y + 72, 0x825239)
    trapezoid(x - 19, x - 8, y + 12, x - 96, x - 72, y + 72, 0xba7148)
    for i in 0..3 {
        line(x - 39 - i * 2, y + 24 + i * 2, x - 20 - i * 2, y + 37 + i * 2, INK)
        line(x - 39 - i * 2, y + 25 + i * 2, x - 20 - i * 2, y + 38 + i * 2, 0xd18d56)
    }
    box(x - 28, y - 4, 38, 34, 8, BLACK)
    box(x - 26, y - 3, 32, 28, 6, 0x37383b)
    for i in 0..4 {
        box(x - 23 - i * 2, y + i * 6, 24, 7, 2, BLACK)
        box(x - 22 - i * 2, y + i * 6, 19, 5, 2, 0x684636)
        rect(x - 19 - i * 2, y + i * 6, 13, 1, 0xaa7350)
    }
}

fun flashArt(x, y: int) {
    if hero.flash <= 0.0 {
        return
    }
    r := int(hero.flash * (hero.weapon == 2 ? 52.0 : 37.0))
    flare(x, y, r * 2, 0xff842d, 129, 0.0 + 0.02)
    for k in 0..14 {
        a := f64(k) * TAU / 14.0
        len := r * (60 + hashNoise(k, ticks) % 85) / 100
        for j in 0..len {
            dx := int(math.cos(a) * f64(j))
            dy := int(math.sin(a) * f64(j))
            radius := (len - j) / 7
            disc(x + dx, y + dy, radius, j < len / 2 ? 0xffe969 : 0xff9d27)
        }
    }
    disc(x, y, r / 2, 0xfffba6)
    disc(x, y, r / 3, 0xffffff)
}

fun repeater(x, y: int) {
    sleeve(x + 3, y + 57)
    // Muzzle shroud, upper receiver, laminated rails.
    box(x - 14, y, 29, 25, 5, BLACK)
    box(x - 12, y + 2, 24, 19, 4, 0x45535a)
    rect(x - 8, y + 2, 15, 2, EDGE)
    trapezoid(x - 14, x + 12, y + 7, x + 5, x + 65, y + 57, BLACK)
    trapezoid(x - 12, x + 11, y + 9, x + 5, x + 55, y + 53, 0x54676b)
    trapezoid(x - 11, x - 7, y + 9, x + 7, x + 15, y + 55, 0x9ea695)
    trapezoid(x + 6, x + 11, y + 9, x + 37, x + 55, y + 53, 0x273442)
    for i in 0..5 {
        yy := y + 11 + 5 * i
        line(x - 9 + i * 2, yy, x + 12 + i * 4, yy, BLACK)
        line(x - 9 + i * 2, yy + 1, x + 13 + i * 4, yy + 1, 0x909a8e)
    }
    box(x - 9, y + 7, 17, 5, 1, BLACK)
    rect(x - 3, y - 5, 6, 13, BLACK)
    rect(x - 1, y - 4, 2, 5, AQUA)
    // Forward grip housing and warm side plating.
    trapezoid(x - 17, x + 1, y + 25, x - 11, x + 35, y + 90, BLACK)
    trapezoid(x - 14, x - 5, y + 29, x - 8, x + 29, y + 88, 0xb64c2c)
    trapezoid(x - 12, x - 6, y + 29, x - 6, x + 12, y + 71, 0xf3893b)
    for k in 0..4 {
        line(x - 10 + k, y + 36 + k * 6, x - 5 + k * 2, y + 40 + k * 6, 0x502e29)
    }
    trapezoid(x - 7, x + 35, y + 32, x + 11, x + 89, y + 89, BLACK)
    trapezoid(x - 4, x + 33, y + 34, x + 13, x + 82, y + 86, 0x4b5c62)
    trapezoid(x + 26, x + 33, y + 34, x + 61, x + 82, y + 86, 0x253241)
    trapezoid(x + 3, x + 25, y + 36, x + 22, x + 60, y + 72, 0x75908b)
    for k in 0..3 {
        yy := y + 41 + k * 7
        trapezoid(x + 7 + k * 4, x + 26 + k * 6, yy, x + 10 + k * 4, x + 30 + k * 6, yy + 4, INK)
        line(x + 10 + k * 4, yy + 5, x + 31 + k * 6, yy + 5, 0xa9aea0)
    }
    line(x - 3, y + 36, x + 12, y + 83, 0xcac0a4)
    line(x + 33, y + 35, x + 78, y + 81, 0x899793)
    // Rear sight with a glowing notch.
    box(x + 3, y + 27, 27, 14, 2, BLACK)
    rect(x + 10, y + 26, 12, 8, 0x66767b)
    rect(x + 12, y + 26, 8, 6, 0x26373e)
    rect(x + 6, y + 30, 3, 3, AQUA)
    rect(x + 24, y + 30, 3, 3, AQUA)
    // Battery well and remaining cell count.
    box(x + 8, y + 63, 65, 58, 8, BLACK)
    box(x + 11, y + 65, 59, 46, 6, 0x35434d)
    rect(x + 17, y + 65, 47, 2, 0x899893)
    box(x + 17, y + 70, 45, 24, 4, BLACK)
    box(x + 20, y + 73, 39, 18, 3, 0x102e35)
    centered(x + 39, y + 75, "{hero.cells}", hero.cells < 10 ? CORAL : AQUA, 2)
    for i in 0..5 {
        rect(x + 15 + i * 11, y + 98, 8, 2, i * 30 < hero.cells ? AQUA : INK)
    }
    for i in 0..2 {
        disc(x + 14 + i * 51, y + 73, 2, BLACK)
        px(x + 14 + i * 51, y + 72, EDGE)
    }
}

fun scattergun(x, y: int) {
    pump := hero.cooldown > 6 && hero.cooldown < 31 ? 12 - absi(hero.cooldown - 18) : 0
    sleeve(x - 8 + pump, y + 51 + pump)
    for j in 0..2 {
        a := x - 18 + j * 34
        box(a - 12, y, 27, 32, 6, BLACK)
        box(a - 10, y + 2, 23, 26, 5, METAL)
        trapezoid(a - 12, a + 13, y + 8, a - 5 + j * 20, a + 37 + j * 20, y + 71, BLACK)
        trapezoid(a - 10, a + 11, y + 8, a - 2 + j * 20, a + 34 + j * 20, y + 69, 0x43515c)
        trapezoid(a - 9, a - 3, y + 7, a + j * 20, a + 6 + j * 20, y + 66, 0x899899)
        trapezoid(a - 7, a - 5, y + 8, a + 2 + j * 20, a + 4 + j * 20, y + 64, 0xd5cfaf)
        for k in 0..3 {
            line(a - 10 + k + j * k, y + 9 + k * 4, a + 11 + k * 2 + j * k, y + 9 + k * 4, INK)
        }
    }
    trapezoid(x - 5, x + 5, y + 2, x + 16, x + 28, y + 61, BLACK)
    trapezoid(x - 2, x + 2, y + 5, x + 18, x + 24, y + 60, 0xa65432)
    rect(x - 2, y - 2, 4, 6, GOLD)
    trapezoid(x - 30 + pump, x + 47 + pump, y + 29 + pump, x - 19 + pump, x + 62 + pump, y + 59 + pump, BLACK)
    for j in 0..4 {
        a := x - 27 + pump + j * 2
        b := y + 31 + pump + 6 * j
        box(a, b, 72 + j, 5, 2, 0x94472a)
        rect(a + 2, b, 67 + j, 2, 0xe7833a)
        rect(a + 5, b, 12, 1, 0xffc15d)
    }
    trapezoid(x - 15, x + 49, y + 49, x - 5, x + 98, y + 113, BLACK)
    trapezoid(x - 12, x + 48, y + 51, x - 1, x + 90, y + 110, 0x374852)
    trapezoid(x - 9, x + 41, y + 52, x + 1, x + 71, y + 94, 0x647376)
    trapezoid(x - 2, x + 33, y + 55, x + 8, x + 58, y + 89, INK)
    for k in 0..5 {
        line(x + 2 + k * 2, y + 58 + k * 5, x + 33 + k * 4, y + 58 + k * 5, 0xa7a590)
        line(x + 2 + k * 2, y + 59 + k * 5, x + 33 + k * 4, y + 59 + k * 5, 0x4f5655)
    }
    box(x, y + 81, 75, 31, 5, BLACK)
    box(x + 3, y + 84, 69, 26, 3, RUST)
    rect(x + 10, y + 85, 53, 3, ORANGE)
    label(x + 12, y + 93, "MK II", WHITE)
}

fun drawWeapon() {
    x := W / 2 + 17 + int(math.sin(hero.bob) * hero.movement * 5.0 - hero.sway + hero.recoil * 4.0)
    y := 171 + int(absf(math.sin(hero.bob)) * hero.movement * 6.0 + math.sin(cam.seconds * 2.7) * 1.0 + hero.recoil * 7.0 + hero.swap * 91.0)
    flashArt(x, y - 3)
    if hero.weapon == 2 {
        scattergun(x, y + 3)
    }
    else {
        repeater(x, y)
    }
}
