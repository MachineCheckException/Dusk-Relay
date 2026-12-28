import "std:math"

fun goalName() -> string {
    if foreignMap {
        return "EXPLORE THE SECTOR"
    }
    if !hero.fuse {
        return "FIND THE FUSE"
    }
    if !hero.online {
        return "RESTART THE RELAY"
    }
    return "REACH EXTRACTION"
}

fun goalColor() -> int = hero.online ? 0x9fe879 : hero.fuse ? GOLD : AQUA

fun clockText() -> string {
    s := ticks / 70
    m := s / 60
    if s % 60 < 10 {
        return "{m}:0{s%60}"
    }
    return "{m}:{s%60}"
}

fun crosshair() {
    x := W / 2
    y := H / 2
    r := 4 + int(hero.recoil * 5.0)
    c := hero.mark > 0.0 ? CORAL : WHITE
    rect(x - 1, y - 1, 3, 3, BLACK)
    px(x, y, c)
    for i in 0..4 {
        a := i % 2 == 0 ? 1 : -1
        b := i < 2 ? 1 : -1
        if hero.mark > 0.0 {
            line(x + a * 6, y + b * 6, x + a * 10, y + b * 10, BLACK)
            line(x + a * 5, y + b * 5, x + a * 9, y + b * 9, c)
        } else if i < 2 {
            rect(x + a * r - 2, y - 1, 5, 3, BLACK)
            rect(x + a * r - 1, y, 3, 1, c)
        } else {
            rect(x - 1, y + a * r - 2, 3, 5, BLACK)
            rect(x, y + a * r - 1, 1, 3, c)
        }
    }
}

fun diamond(x, y, r, c: int) {
    line(x - r, y, x, y - r, c)
    line(x, y - r, x + r, y, c)
    line(x + r, y, x, y + r, c)
    line(x, y + r, x - r, y, c)
}

fun hud() {
    if hero.hurt > 0.025 {
        for y in 0..H {
            for x in 0..W {
                edge := mini(mini(x, W - 1 - x), mini(y, H - 1 - y))
                n := int(f64(maxi(0, 156 - edge * 3)) * hero.hurt * (1.0 + hitSide * (f64(x) / f64(W) - 0.5)))
                if n > 0 {
                    pixels[y * W + x] = u32(mix(int(pixels[y * W + x]), 0xd51b14, n))
                }
            }
        }
    }
    crosshair()
    // The reticle follows pitch via the projection horizon, not the HUD.
    gc := goalColor()
    name := goalName()
    width := 28 + name.len * 6
    fadeRect(10, 10, width, 17, BLACK, 215)
    rect(10, 10, 2, 17, gc)
    diamond(21, 18, 4, gc)
    px(21, 18, gc)
    label(31, 15, &name, WHITE)
    if !foreignMap {
        delta := minus(goalPoint(), hero.p)
        heading := wrapAngle(angle(delta) - hero.yaw)
        tx := clampi(W / 2 + int(heading * FOCAL), width + 30, W - 94)
        diamond(tx, 16, 6, BLACK)
        diamond(tx, 16, 5, gc)
        if absf(heading) < 0.6 {
            disc(tx, 16, 1, WHITE)
        }
        else {
            label(tx + (heading > 0.0 ? 9 : -13), 13, heading > 0.0 ? ">" : "<", BLACK)
        }
    }
    stats := "{hero.kills}/{enemies}"
    w := stats.len * 6 + 28
    fadeRect(W - w - 10, 10, w, 17, BLACK, 210)
    box(W - w - 5, 15, 12, 7, 2, METAL)
    rect(W - w - 3, 17, 8, 2, CORAL)
    label(W - w + 12, 15, &stats, WHITE)
    // Slanted instrument plates, deliberately clear of the gun's silhouette.
    trapezoid(10, 111, 225, 10, 101, 259, INK)
    trapezoid(10, 109, 225, 10, 100, 257, BLACK)
    hpColor := hero.hp <= 30 ? CORAL : AQUA
    rect(10, 225, 2, 35, hpColor)
    rect(19, 236, 13, 5, hpColor)
    rect(23, 232, 5, 13, hpColor)
    label(39, 231, "{hero.hp}", WHITE, 2)
    if hero.armor > 0 {
        label(78, 237, "+{hero.armor}", AQUA)
    }
    for i in 0..10 {
        rect(18 + i * 8, 250, 7, 4, i * 10 < hero.hp ? hpColor : 0x33404a)
    }
    current := hero.weapon == 1 ? hero.cells : hero.shells
    color := current < 5 ? CORAL : GOLD
    trapezoid(376, 469, 225, 366, 469, 259, INK)
    trapezoid(378, 469, 225, 368, 469, 257, BLACK)
    rect(468, 225, 2, 35, color)
    label(384, 232, hero.weapon == 1 ? "PULSE" : "SHELL", color)
    label(384, 246, hero.weapon == 1 ? "01" : "02", MUTED)
    for k in 0..3 {
        rect(402 + k * 5, 247, 3, 6, color)
        px(403 + k * 5, 246, color)
    }
    label(460 - (6 * "{current}".len - 1) * 2, 236, "{current}", WHITE, 2)
    if prompt.len > 0 {
        fadeRect(W / 2 - prompt.len * 3 - 6, 151, prompt.len * 6 + 12, 16, BLACK, 214)
        centered(W / 2, 155, &prompt, GOLD)
    }
    if messageTime > 0 {
        fadeRect(W / 2 - message.len * 3 - 6, 34, message.len * 6 + 12, 15, BLACK, 205)
        centered(W / 2, 38, &message, WHITE)
    }
}

fun automap() {
    fadeRect(0, 0, W, H, 0x08141d, 235)
    for i in 0..W / 16 + 1 {
        rect(i * 16, 0, 1, H, 0x13252e)
    }
    for i in 0..H / 16 + 1 {
        rect(0, i * 16, W, 1, 0x13252e)
    }
    scale := foreignMap ? 6.0 : 7.6
    center := foreignMap ? hero.p : vec(23.5, 16.0)
    for i in 0..walls.len {
        a := walls[i].front
        b := walls[i].back
        z := zones[a].tag > 0 ? a : b
        door := z >= 0 && zones[z].tag > 0
        if foreignMap && !walls[i].seen {
            continue
        }
        if b >= 0 && !door && absf(zones[a].low - zones[b].low) < 0.05 {
            continue
        }
        p := plus(vec(240.0, 137.0), mul(minus(walls[i].p, center), scale))
        q := plus(p, mul(walls[i].v, scale))
        color := b >= 0 ? 0x3e5558 : walls[i].seen ? 0xdbdfca : 0x62747b
        if door {
            color = zones[z].opening ? 0x416456 : zones[z].tag == 2 ? AQUA : GOLD
        }
        line(int(p.x), int(p.y), int(q.x), int(q.y), color)
    }
    if !foreignMap {
        g := plus(vec(240.0, 137.0), mul(minus(goalPoint(), center), scale))
        diamond(int(g.x), int(g.y), 6, goalColor())
        diamond(int(g.x), int(g.y), 3, goalColor())
    }
    for a in &actors {
        if a.active && a.awake && a.hp > 0 {
            pt := plus(vec(240.0, 137.0), mul(minus(a.p, center), scale))
            rect(int(pt.x) - 1, int(pt.y) - 1, 3, 3, CORAL)
        }
    }
    p := plus(vec(240.0, 137.0), mul(minus(hero.p, center), scale))
    f := dir(hero.yaw)
    tip := plus(p, mul(f, 8.0))
    for k in 0..2 {
        end := plus(minus(p, mul(f, 4.0)), mul(perp(f), k == 0 ? -4.0 : 4.0))
        line(int(tip.x), int(tip.y), int(end.x), int(end.y), WHITE)
        line(int(p.x), int(p.y), int(end.x), int(end.y), WHITE)
    }
    rect(0, 0, W, 22, BLACK)
    rect(0, H - 20, W, 20, BLACK)
    label(12, 8, "09  /  SITE MAP", WHITE)
    label(12, H - 13, goalName(), goalColor())
    label(367, H - 13, "TAB   CLOSE MAP", MUTED)
    label(338, 8, "SIMULATION PAUSED", GOLD)
}

fun logo(x, y: int, msg: &string, color: int) {
    for k in 0..msg.len {
        bits := glyph[int(msg[k])]
        for j in 0..42 {
            skew := (41 - j) / 5
            for i in 0..5 {
                if ((bits >> (34 - j / 6 * 5 - i)) & 1) != 0 {
                    rect(x + k * 38 + i * 6 + skew, y + j, 9, 1, j == 32 || j == 34 ? dim(color, 202) : color)
                }
            }
        }
    }
}

fun title(seconds: f64) {
    // Loop a view into the actual level behind the title treatment.
    if !foreignMap {
        cam = Camera{p: vec(9.55, 17.35), zone: locate(vec(9.55, 17.35)),
            yaw: -0.17 + math.sin(seconds * 0.24) * 0.065, eye: 0.66, horizon: 150.0, seconds: seconds}
    } else {
        cameraPlayer()
    }
    renderWorld()
    objects()
    for y in 0..H {
        for x in 0..W {
            k := x + y * W
            a := clampi(274 - x + 48 - y / 4, 0, 234)
            pixels[k] = u32(mix(int(pixels[k]), 0x091623, a))
        }
    }
    rect(24, 22, 27, 3, GOLD)
    label(60, 20, "KONTUR  /  09", WHITE)
    logo(26, 48, "DUSK", BLACK)
    logo(26, 95, "RELAY", BLACK)
    logo(24, 45, "DUSK", WHITE)
    logo(24, 92, "RELAY", GOLD)
    label(26, 146, foreignMap ? "EXTERNAL WAD  /  FIELD TEST" : "01   /   THE SPILLWAY", WHITE)
    glow := int(24.0 + 22.0 * math.sin(seconds * 3.0))
    trapezoid(24, 180, 181, 24, 173, 204, tint(GOLD, glow - 22))
    label(34, 189, ">  ENTER  /  DEPLOY", BLACK)
    label(26, 218, "WASD   MOVE     MOUSE   AIM", WHITE)
    label(26, 231, "LMB    FIRE     E       USE", WHITE)
    label(26, 244, "TAB    MAP      ESC     QUIT", MUTED)
}

fun overlay() {
    fadeRect(0, 0, W, H, BLACK, 179)
    rect(90, 39, 300, 192, BLACK)
    rect(90, 39, 300, 2, mode == DEAD ? CORAL : GOLD)
    if mode == PAUSE {
        centered(240, 58, "PAUSED", WHITE, 3)
        label(115, 97, "WASD    MOVE       SHIFT    RUN", MUTED)
        label(115, 111, "MOUSE   AIM        LMB      FIRE", MUTED)
        label(115, 125, "E       USE        1 / 2    WEAPON", MUTED)
        label(115, 139, "TAB     MAP        F11      FULLSCREEN", MUTED)
        label(115, 153, muted ? "M       SOUND OFF  R        RESTART" : "M       SOUND ON   R        RESTART", MUTED)
        label(115, 167, indexed ? "P       256 COLORS" : "P       TRUE COLOR", MUTED)
        centered(240, 184, "ESC  /  RESUME", AQUA, 2)
        centered(240, 209, "Q  /  RETURN TO TITLE", MUTED)
    } else {
        centered(240, 61, mode == DEAD ? "SIGNAL LOST" : "RELAY ONLINE", mode == DEAD ? CORAL : AQUA, 3)
        label(132, 106, "TIME      {clockText()}", WHITE)
        label(132, 122, "SENTRIES  {hero.kills} / {enemies}", WHITE)
        label(132, 138, "ACCURACY  {hero.hits*100/maxi(1,hero.shots)}%", WHITE)
        if !foreignMap {
            label(132, 154, hero.secret ? "SECRET    1 / 1" : "SECRET    0 / 1", GOLD)
        }
        centered(240, 185, "ENTER  /  RETRY", GOLD, 2)
        centered(240, 210, "ESC  /  TITLE", MUTED)
    }
}

fun frame(seconds: f64) {
    defer {
        if indexed {
            presentPalette()
        }
    }
    if mode == TITLE {
        title(seconds)
        return
    }
    cameraPlayer()
    renderWorld()
    objects()
    drawWeapon()
    hud()
    if mapShown {
        automap()
    }
    if mode != PLAY {
        overlay()
    }
}
