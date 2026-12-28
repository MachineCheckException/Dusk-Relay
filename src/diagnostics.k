import "std:fmt"
import "std:os"

// A deterministic pilot issues exactly the same per-tick inputs as the SDL
// adapter. No teleportation, extra damage, inventory edits or disabled AI.
fun pilot(to: Vec) -> Input {
    nearest := 14.0
    target := -1
    for i in 0..actors.len {
        if actors[i].hp <= 0 || actors[i].kind == BARREL {
            continue
        }
        d := dist(hero.p, actors[i].p)
        if d < nearest && visible(hero.p, actors[i].p, hero.feet + 0.61, actors[i].z + actors[i].height * 0.5) {
            nearest = d
            target = i
        }
    }
    delta := minus(to, hero.p)
    aim := angle(delta)
    if target >= 0 {
        aim = angle(minus(actors[target].p, hero.p))
    }
    turn := clampf(wrapAngle(aim - hero.yaw), -0.18, 0.18)
    face := dir(hero.yaw + turn)
    move := mul(unit(delta), minf(1.0, length(delta) * 2.0))
    if target >= 0 && nearest < 3.0 {
        move = vec(0.0, 0.0)
    }
    return Input{forward: dot(face, move), strafe: cross(face, move), turn: turn,
        fire: target >= 0 && absf(wrapAngle(aim - hero.yaw - turn)) < 0.018, use: true}
}

captureDir: string

fun checkpoint(name: &string) -> void or string {
    if captureDir.len > 0 {
        frame(f64(ticks) * STEP)
        screenshot(os.path_join(&captureDir, "{name}.ppm"))?
    }
    return ok
}

fun go(x, y: f64) -> void or string {
    to := vec(x, y)
    for _ in 0..480 {
        if dist(hero.p, to) < 0.20 || mode == WON {
            return ok
        }
        if mode == DEAD {
            break
        }
        simulation(pilot(to))
        if ticks % 24 == 0 {
            frame(f64(ticks) * STEP)
        }
    }
    return fail "route blocked on way to ({x}, {y}) at ({hero.p.x}, {hero.p.y}) HP {hero.hp}, mode {mode}, {hero.kills} kills"
}

fun walkthrough() -> void or string {
    startRound()
    go(10.0, 17.5)?
    go(15.5, 17.5)?
    go(15.5, 12.15)?
    go(15.5, 8.0)?
    checkpoint("service")?
    go(17.25, 5.25)?
    if !hero.fuse {
        return fail "fuse not collected"
    }
    go(15.5, 8.5)?
    go(15.5, 17.5)?
    go(15.75, 23.5)?
    go(16.0, 28.0)?
    if !hero.secret || hero.armor <= 0 {
        return fail "vault not reached"
    }
    go(15.75, 17.5)?
    go(22.8, 17.5)?
    if !hero.shotgun {
        return fail "scattergun not collected"
    }
    go(26.5, 17.5)?
    checkpoint("gate")?
    go(33.2, 17.5)?
    if !hero.online {
        for _ in 0..24 {
            simulation(Input{turn: wrapAngle(-hero.yaw), use: true})
        }
    }
    if !hero.online {
        return fail "relay did not switch on"
    }
    checkpoint("reactor")?
    go(33.2, 16.3)?
    go(35.6, 16.3)?
    go(37.5, 17.5)?
    go(43.2, 17.5)?
    if mode != WON {
        return fail "missing extraction"
    }
    if hero.kills != enemies {
        return fail "surviving sentry on reference route"
    }
    checkpoint("victory")?
    fmt.println("PASS: extracted at {clockText()}, HP {hero.hp}, kills {hero.kills}/{enemies}, secret 1/1, {ticks} input ticks")
    return ok
}

fun selfTest() -> void or string {
    if findLump("playpal") != 0 || findLump("ReLaY01") != 1 || findLump("MISSING") != -1 {
        return fail "WAD hash"
    }
    if zones.len != 24 || walls.len != 508 || enemies != 11 {
        return fail "level counts"
    }
    if locate(vec(0.0, 0.0)) != -1 || locate(terminal) != -1 {
        return fail "void collision"
    }
    if visible(vec(24.0, 17.5), vec(27.5, 17.5), 0.61, 0.61) {
        return fail "closed gate leaks"
    }
    if !visible(hero.p, vec(13.0, 17.5), 0.61, 0.61) {
        return fail "portal sight"
    }
    startRound()
    go(24.4, 17.5)?
    for _ in 0..55 {
        simulation(Input{forward: 1.0, turn: wrapAngle(-hero.yaw), use: true})
    }
    if hero.p.x >= 24.81 || hero.fuse {
        return fail "locked door"
    }
    startRound()
    for _ in 0..2500 {
        simulation(Input{})
        if mode == DEAD {
            break
        }
    }
    if mode != DEAD {
        return fail "enemy attack never hits a stationary player"
    }
    mode = TITLE
    keyEvent(40)
    keyEvent(26)
    for _ in 0..50 {
        simulation(inputTick())
    }
    keyEvent(-26)
    if hero.p.x < 6.0 {
        return fail "keyboard forward"
    }
    keyEvent(43)
    if !mapShown {
        return fail "map"
    }
    keyEvent(41)
    keyEvent(41)
    if mode != PAUSE {
        return fail "pause"
    }
    keyEvent(21)
    if mode != PLAY || ticks != 0 || hero.hp != 100 {
        return fail "restart"
    }
    for _ in 0..100 {
        simulation(Input{forward: -1.0})
    }
    if hero.p.x < 2.19 || hero.p.x > 2.3 {
        return fail "wall collision"
    }
    damage(110, hero.p)
    if mode != DEAD {
        return fail "death"
    }
    keyEvent(40)
    if mode != PLAY || hero.hp != 100 {
        return fail "respawn"
    }
    for i in 0..33 {
        hero.yaw = f64(i) * TAU / 33.0
        frame(f64(i))
        for k in 0..W * H {
            if depth[k] <= 0.0 || depth[k] > FAR {
                return fail "depth at {k}"
            }
        }
    }
    fmt.println("PASS: geometry, occlusion, input, collision, death, respawn, 33 rendered views")
    walkthrough()?
    return ok
}

fun captures(folder: &string) -> void or string {
    if !os.is_dir(folder) {
        os.make_dir(folder)?
    }
    startRound()
    mode = TITLE
    frame(0.0)
    screenshot(os.path_join(folder, "title.ppm"))?
    mode = PLAY
    frame(0.0)
    screenshot(os.path_join(folder, "start.ppm"))?
    for _ in 0..90 {
        simulation(Input{forward: 1.0})
    }
    frame(0.0)
    screenshot(os.path_join(folder, "combat.ppm"))?
    mapShown = true
    frame(0.0)
    screenshot(os.path_join(folder, "map.ppm"))?
    mapShown = false
    mode = PAUSE
    frame(0.0)
    screenshot(os.path_join(folder, "pause.ppm"))?
    if !foreignMap && zones.len == 24 && walls.len == 508 {
        captureDir = folder.clone()
        walkthrough()?
        captureDir.clear()
    }
    return ok
}

fun benchmark() {
    startRound()
    cameraPlayer()
    t := kd_clock()
    for i in 0..360 {
        hero.yaw = spawnAngle + TAU * f64(i) / 360.0
        frame(f64(i) * STEP)
    }
    elapsed := maxi(1, kd_clock() - t)
    fmt.println("360 CPU frames, no vsync or SDL upload: {elapsed/1000} ms, {360000000/elapsed} fps")
}

// Emit a square 32-bit TGA directly from the game's own pixel atlas for
// iconutil. Alpha corners avoid a white plate behind the silhouette.
fun icon(path: &string) -> void or string {
    data: string
    for v in & {0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0, 4, 32, 40} {
        data.push(u8(v))
    }
    for y in 0..1024 {
        for x in 0..1024 {
            u := x / 8
            v := y / 8
            dx := maxi(0, absi(x - 512) - 280)
            dy := maxi(0, absi(y - 512) - 280)
            alpha := dx * dx + dy * dy <= 208 * 208 ? 255 : 0
            c := mix(0x15162f, 0xf0773b, mini(256, v * 3))
            if (u - 64) * (u - 64) + (v - 53) * (v - 53) < 39 * 39 {
                c = 0xffdb8a
            }
            if v > 74 + noiseCurve(u, 16, 19) / 17 {
                c = 0x994444
            }
            if v > 87 + noiseCurve(u, 16, 3) / 18 {
                c = 0x3b293d
            }
            if v > 94 + noiseCurve(u, 12, 5) / 22 {
                c = 0x102332
            }
            a := (u - 6) * 80 / 116
            b := (v - 6) * 80 / 116
            if a >= 0 && a < 80 && b >= 0 && b < 80 {
                color := atlas[DRONE * S * S + b * S + a]
                if color != 0 {
                    c = color
                }
            }
            data.push(u8(blue(c)))
            data.push(u8(green(c)))
            data.push(u8(red(c)))
            data.push(u8(alpha))
        }
    }
    os.write_file(path, &data)?
    return ok
}
