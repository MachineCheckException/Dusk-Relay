import "std:math"

fun launchBolt(i: int, heavy: bool) {
    origin := actors[i].p
    z := actors[i].z + actors[i].height * 0.56
    aim := plus(hero.p, mul(hero.speed, heavy ? 0.18 : 0.06))
    time := maxf(0.1, dist(aim, origin) / (heavy ? 5.5 : 6.4))
    velocity := mul(minus(aim, origin), 1.0 / time)
    shotHead = (shotHead + 1) % 96
    shots[shotHead] = Shot{origin, velocity, z, (hero.feet + 0.5 - z) / time, 4.0, heavy ? 17 : 9}
    side := dot(unit(minus(origin, hero.p)), perp(dir(hero.yaw)))
    effect(BOLT, 0.65, side)
    spray(origin, z, 8, 0xff5322, 0.45)
}

fun enemy(i: int) {
    heavy := actors[i].kind == WALKER
    p := actors[i].p
    toward := minus(hero.p, p)
    distance := length(toward)
    actors[i].phase += heavy ? 0.069 : 0.048
    if !heavy {
        actors[i].z = zones[actors[i].zone].low + 0.39 + math.sin(actors[i].phase) * 0.073
    }
    if distance > 19.0 {
        return
    }
    // Sight is reevaluated every few tics, including while the weapon charges.
    if (ticks + i) % 7 == 0 {
        actors[i].awake = (distance < 10.8 || actors[i].awake) &&
        visible(p, hero.p, actors[i].z + actors[i].height * 0.56, hero.feet + 0.55)
    }
    if !actors[i].awake {
        return
    }
    if actors[i].delay > 0 {
        actors[i].delay -= 1
    }
    if actors[i].timer > 0 {
        actors[i].timer -= 1
        if actors[i].timer == 0 {
            launchBolt(i, heavy)
            actors[i].delay = (heavy ? 94 : 74) + int(random01() * 45.0)
        }
        return
    }
    if actors[i].delay == 0 && distance < 12.5 {
        actors[i].timer = heavy ? 32 : 23
        effect(CHARGE, 0.42)
        return
    }
    face := unit(toward)
    f := distance > 5.0 ? 1.0 : distance < 2.1 ? -0.5 : 0.0
    side := heavy ? 0.32 : 0.78
    walk := plus(mul(face, f), mul(perp(face), math.sin(actors[i].phase * 0.63) * side))
    next := slide(p, mul(walk, (heavy ? 0.92 : 1.54) * STEP), actors[i].zone, actors[i].radius, i)
    zone := locate(next)
    if zone >= 0 {
        actors[i].p = next
        actors[i].zone = zone
        if heavy {
            actors[i].z = zones[zone].low
        }
    }
}

fun simulation(input: Input) {
    if mode != PLAY {
        return
    }
    ticks += 1
    if messageTime > 0 {
        messageTime -= 1
    }
    for i in 0..zones.len {
        if zones[i].opening {
            zones[i].high = minf(zones[i].stop, zones[i].high + 0.036)
        }
    }
    stepPlayer(input)
    if mode != PLAY {
        return
    }
    for i in 0..actors.len {
        if !actors[i].active {
            continue
        }
        actors[i].flash = maxf(0.0, actors[i].flash - 0.18)
        kind := actors[i].kind
        if kind == DRONE || kind == WALKER {
            enemy(i)
        }
        else if kind == RUBBLE && actors[i].timer > 0 {
            actors[i].timer -= 1
        }
        else if kind >= AMMO && kind <= FUSE && dist(hero.p, actors[i].p) < 0.63 &&
        visible(hero.p, actors[i].p, hero.feet + 0.54, actors[i].z + 0.22) {pickup(i)}
    }
    for i in 0..96 {
        if shots[i].life <= 0.0 {
            continue
        }
        p := shots[i].p
        z := shots[i].z
        next := plus(p, mul(shots[i].speed, STEP))
        h := z + shots[i].dz * STEP
        shots[i].life -= STEP
        if !visible(p, next, z, h) || locate(next) < 0 {
            shots[i].life = 0.0
            spray(p, z, 8, palette[216])
        } else if dist(next, hero.p) < 0.26 && h > hero.feet && h < hero.feet + 0.97 {
            shots[i].life = 0.0
            damage(shots[i].damage, p)
        } else {
            shots[i].p = next
            shots[i].z = h
            if ticks % 2 == 0 {
                spray(p, z, 1, palette[248], 0.1)
            }
        }
    }
    for i in 0..512 {
        if dust[i].remaining <= 0.0 {
            continue
        }
        dust[i].remaining -= STEP
        dust[i].p = plus(dust[i].p, mul(dust[i].speed, STEP))
        dust[i].z += dust[i].dz * STEP
        dust[i].dz -= 10.1 * STEP
    }
}

fun cameraPlayer() {
    cam = Camera{p: hero.p, yaw: hero.yaw, eye: hero.feet + 0.61 + math.sin(hero.bob * 2.0) * hero.movement * 0.022,
        horizon: f64(H) / 2.0 + hero.pitch + hero.recoil * 3.0, flash: hero.flash,
        seconds: f64(ticks) * STEP, zone: hero.zone, online: hero.online}
}

fun goalPoint() -> Vec {
    if !hero.fuse {
        return keyPoint
    }
    if !hero.online {
        return terminal
    }
    return extraction
}
