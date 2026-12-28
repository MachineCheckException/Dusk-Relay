import "std:math"

const TITLE = 0
const PLAY = 1
const PAUSE = 2
const DEAD = 3
const WON = 4
const DRONE = 1
const WALKER = 2
const BARREL = 3
const AMMO = 4
const MED = 5
const SHELLS = 6
const SCATTER = 7
const SHIELD = 8
const FUSE = 9
const BEACON = 10
const POST = 11
const RUBBLE = 12

struct Player {
    p, speed: Vec
    yaw, pitch, feet, bob, movement, sway, recoil, hurt, flash, mark, swap: f64
    zone, hp, armor, cells, shells, weapon, cooldown, kills, shots, hits: int
    shotgun, fuse, online, secret: bool
}

struct Actor {
    p: Vec
    z, radius, height, phase, flash, aim: f64
    kind, hp, delay, timer, zone: int
    active, awake: bool
}

struct Input {
    forward, strafe, turn, look: f64
    fast, fire, use, change: bool
    gun: int
}

struct Particle {
    p, speed: Vec
    z, dz, remaining, size: f64
    c: int
}

struct Shot {
    p, speed: Vec
    z, dz, life: f64
    damage: int
}

hero: Player
actors: list[Actor]
shots: Shot[96]
dust: Particle[512]
dustHead: int
shotHead: int
ticks: int
enemies: int
mode: int
mapShown: bool
message: string
messageTime: int
keyPoint: Vec
terminal: Vec
extraction: Vec
footTimer: int
hitSide: f64
prompt: string
useZone: int
usingCore: bool
exitLine: bool

fun notify(msg: &string, length: int = 117) {
    message = msg.clone()
    messageTime = length
}

fun spawn(p: Vec, kind: int) {
    if actors.len >= 1024 {
        return
    }
    z := locate(p)
    if z < 0 {
        return
    }
    a := Actor{p: p, kind: kind, z: zones[z].low, zone: z, active: true, phase: random01() * TAU,
        height: 0.39, radius: 0.19, delay: 35 + int(random01() * 65.0)}
    switch kind {
    case DRONE:
        a.hp = 42
        a.z += 0.39
        a.height = 0.58
        a.radius = 0.295
        enemies += 1
    case WALKER:
        a.hp = 95
        a.height = 1.06
        a.radius = 0.33
        enemies += 1
    case BARREL:
        a.hp = 18
        a.height = 0.72
        a.radius = 0.24
    case FUSE:
        a.height = 0.61
        keyPoint = p
    case SCATTER:
        a.height = 0.49
    case BEACON:
        a.height = 1.34
    case POST:
        a.height = 1.45
    }
    actors.push(a)
}

fun startRound() {
    hero = Player{p: spawnPoint, yaw: spawnAngle, zone: locate(spawnPoint), hp: 100, cells: 64, weapon: 1}
    hero.feet = zones[hero.zone].low
    actors.clear()
    rng = 124679
    enemies = 0
    ticks = 0
    shotHead = 0
    dustHead = 0
    footTimer = 0
    mapShown = false
    messageTime = 0
    prompt.clear()
    terminal = spawnPoint
    extraction = spawnPoint
    keyPoint = spawnPoint
    for i in 0..96 {
        shots[i].life = 0.0
    }
    for i in 0..512 {
        dust[i].remaining = 0.0
    }
    for i in 0..walls.len {
        walls[i].seen = false
    }
    for i in 0..zones.len {
        zones[i].seen = false
        if zones[i].tag > 0 {
            zones[i].high = zones[i].low
            zones[i].opening = false
        }
    }
    for s in &spawns {
        switch s.kind {
        case 3001, 3004, 9, 58, 3006:
            spawn(s.p, DRONE)
        case 3002, 3003, 3005, 65, 66, 67, 68, 69, 71, 84, 7, 16:
            spawn(s.p, WALKER)
        case 2007, 2048, 2002, 2047:
            spawn(s.p, AMMO)
        case 2011, 2012, 2013, 2014:
            spawn(s.p, MED)
        case 2018, 2019, 2015:
            spawn(s.p, SHIELD)
        case 2001, 82:
            spawn(s.p, SCATTER)
        case 2008, 2049:
            spawn(s.p, SHELLS)
        case 2035:
            spawn(s.p, BARREL)
        case 9001:
            if !foreignMap {
                spawn(s.p, FUSE)
            }
        case 9002:
            if !foreignMap {
                terminal = s.p
            }
        case 9003:
            if !foreignMap {
                extraction = s.p
            }
        case 9004:
            if !foreignMap {
                spawn(s.p, BEACON)
            }
        case 9005:
            if !foreignMap {
                spawn(s.p, POST)
            }
        }
    }
    mode = PLAY
}

fun wallBlocks(i, z: int, feet: f64) -> bool {
    other := adjacent(i, z)
    return other < 0 || (walls[i].flags & 1) != 0 || zones[other].low > feet + 0.38 ||
    zones[other].high < maxf(zones[other].low, feet) + 0.87
}

fun validSpot(p: Vec, from: int, radius: f64, ignore: int) -> bool {
    z := locate(p)
    if z < 0 || zones[z].low > zones[from].low + 0.38 || zones[z].high - zones[z].low < 0.87 {
        return false
    }
    // Check both sides when crossing a portal to keep the actor's shoulders
    // out of neighboring solid corners.
    for pass in 0..2 {
        s := pass == 0 ? z : from
        if pass == 1 && s == z {
            break
        }
        i := zones[s].head
        for i >= 0 {
            if wallBlocks(i, s, zones[s].low) && distanceToLine(p, i) < radius {
                return false
            }
            i = nextEdge(i, s)
        }
    }
    if ignore >= 0 && dist(hero.p, p) < 0.21 + radius {
        return false
    }
    for i in 0..actors.len {
        if i == ignore || !actors[i].active || actors[i].kind > BARREL {
            continue
        }
        if dist(p, actors[i].p) < radius + actors[i].radius {
            return false
        }
    }
    return true
}

fun slide(p, delta: Vec, z: int, radius: f64, ignore: int) -> Vec {
    next := plus(p, delta)
    if validSpot(next, z, radius, ignore) {
        return next
    }
    nx := vec(next.x, p.y)
    ny := vec(p.x, next.y)
    if validSpot(nx, z, radius, ignore) {
        return nx
    }
    if validSpot(ny, z, radius, ignore) {
        return ny
    }
    return p
}

fun visible(a, b: Vec, az, bz: f64) -> bool {
    z := locate(a)
    if z < 0 {
        return false
    }
    v := minus(b, a)
    near := -0.0000001
    for _ in 0..96 {
        hit := trace(a, v, z, near, 1.0)
        if hit.id < 0 {
            return true
        }
        z = adjacent(hit.id, z)
        if z < 0 {
            return false
        }
        h := lerp(az, bz, hit.d)
        if h < zones[z].low || h >= zones[z].high {
            return false
        }
        near = hit.d + 0.0000001
    }
    return false
}

fun spray(p: Vec, h: f64, count, c: int, scale: f64 = 1.0) {
    for _ in 0..count {
        dustHead = (dustHead + 1) % 512
        dust[dustHead] = Particle{p: p, z: h, speed: mul(dir(random01() * TAU), scale * (0.6 + random01() * 2.9)),
            dz: scale * (random01() * 4.5 - 1.6), remaining: 0.12 + random01() * 0.32,
            size: 0.009 + random01() * 0.021, c: random01() < 0.27 ? 0xffe6aa : c}
    }
}

fun damage(n: int, source: Vec) {
    if hero.hp <= 0 {
        return
    }
    absorbed := mini(hero.armor, (n * 2) / 3)
    hero.armor -= absorbed
    hero.hp = maxi(0, hero.hp - n + absorbed)
    hero.hurt = minf(1.0, hero.hurt + 0.58)
    hitSide = dot(perp(dir(hero.yaw)), unit(minus(source, hero.p)))
    effect(HURT, 0.68, hitSide)
    if hero.hp == 0 {
        mode = DEAD
    }
}

fun hurtActor(i, amount: int) {
    if !actors[i].active || actors[i].hp <= 0 {
        return
    }
    actors[i].hp -= amount
    actors[i].awake = true
    actors[i].flash = 1.0
    p := actors[i].p
    h := actors[i].z + actors[i].height * 0.5
    spray(p, h, 5, 0xff882c)
    if actors[i].hp > 0 {
        return
    }
    explosive := actors[i].kind == BARREL
    if !explosive {
        hero.kills += 1
    }
    actors[i].hp = 0
    actors[i].kind = RUBBLE
    actors[i].height = 0.24
    actors[i].z = zones[actors[i].zone].low
    actors[i].timer = 18
    spray(p, h, explosive ? 52 : 26, 0xff5418, 1.35)
    effect(BLAST, 0.88)
    if explosive {
        d := dist(hero.p, p)
        if d < 2.8 && visible(p, hero.p, h, hero.feet + 0.53) {
            damage(int(54.0 - 18.0 * d), p)
        }
        for j in 0..actors.len {
            if actors[j].hp <= 0 {
                continue
            }
            range := dist(p, actors[j].p)
            if range < 3.6 && visible(p, actors[j].p, h, actors[j].z + 0.3) {
                hurtActor(j, int(145.0 - range * 37.0))
            }
        }
    }
}

fun autoAim(yaw, spread: f64) -> int {
    face := dir(yaw)
    winner := -1
    best := 36.0
    for i in 0..actors.len {
        if !actors[i].active || actors[i].hp <= 0 {
            continue
        }
        diff := minus(actors[i].p, hero.p)
        d := dot(diff, face)
        if d <= 0.0 || d >= best || absf(cross(face, diff)) > actors[i].radius + d * spread {
            continue
        }
        aim := hero.feet + 0.61 + hero.pitch * d / FOCAL
        mid := actors[i].z + actors[i].height * 0.5
        if absf(aim - mid) > actors[i].height * 0.55 + 0.22 + d * 0.054 {
            continue
        }
        if visible(hero.p, actors[i].p, hero.feet + 0.61, mid) {
            winner = i
            best = d
        }
    }
    return winner
}

fun impact(yaw: f64) {
    face := dir(yaw)
    near := 0.0
    z := hero.zone
    for _ in 0..64 {
        hit := trace(hero.p, face, z, near, 28.0)
        if hit.id < 0 {
            return
        }
        z = adjacent(hit.id, z)
        h := hero.feet + 0.61 + hero.pitch * hit.d / FOCAL
        if z < 0 || h <= zones[z].low || h >= zones[z].high {
            spray(plus(hero.p, mul(face, hit.d - 0.045)), h, 6, 0xff9135, 0.65)
            return
        }
        near = hit.d + 0.0000001
    }
}

fun weapon(which: int) {
    if hero.weapon == which || (which == 2 && !hero.shotgun) {
        return
    }
    hero.weapon = which
    hero.swap = 1.0
    hero.cooldown = maxi(hero.cooldown, 14)
    effect(SWITCH, 0.7)
}

fun shoot() {
    heavy := hero.weapon == 2
    if (heavy && hero.shells == 0) || (!heavy && hero.cells == 0) {
        effect(EMPTY)
        hero.cooldown = 16
        if heavy && hero.cells > 0 {
            weapon(1)
        }
        else if !heavy && hero.shotgun && hero.shells > 0 {
            weapon(2)
        }
        else {
            notify("OUT OF AMMO  /  FIND SUPPLIES", 45)
        }
        return
    }
    hero.shots += 1
    hero.flash = 1.0
    hero.recoil = heavy ? 1.6 : 1.0
    if heavy {
        hero.shells -= 1
        hero.cooldown = 43
        effect(BURST)
    }
    else {
        hero.cells -= 1
        hero.cooldown = 10
        effect(PULSE)
    }
    connected := false
    n := heavy ? 9 : 1
    for k in 0..n {
        yaw := hero.yaw + (heavy ? (f64(k) - 4.0) * 0.024 + (random01() - 0.5) * 0.01 : 0.0)
        target := autoAim(yaw, heavy ? 0.008 : 0.015)
        if target >= 0 {
            connected = true
            hurtActor(target, heavy ? 16 : 22)
        } else {
            impact(yaw)
        }
    }
    if connected {
        effect(HIT, 0.4)
        hero.hits += 1
        hero.mark = 1.0
    }
}

fun pickup(i: int) {
    switch actors[i].kind {
    case AMMO:
        if hero.cells >= 150 {
            return
        }
        hero.cells = mini(150, hero.cells + 30)
        notify("PULSE CELLS  +30")
    case MED:
        if hero.hp == 100 {
            return
        }
        hero.hp = mini(100, hero.hp + 35)
        notify("MED KIT  +35")
    case SHELLS:
        if hero.shells >= 40 {
            return
        }
        hero.shells = mini(40, hero.shells + 8)
        notify("SHELLS  +8")
    case SCATTER:
        hero.shotgun = true
        hero.shells = mini(40, hero.shells + 12)
        weapon(2)
        notify("SCATTERGUN  /  1  2  TO SWITCH")
    case SHIELD:
        if hero.armor >= 100 {
            return
        }
        hero.armor = mini(100, hero.armor + 60)
        notify("ARMOR  +60")
    case FUSE:
        hero.fuse = true
        notify("FUSE ACQUIRED  /  EAST GATE UNLOCKED", 185)
    default:
        return
    }
    actors[i].active = false
    effect(ITEM, 0.72)
}

fun interaction(use: bool) {
    prompt.clear()
    useZone = -1
    usingCore = false
    exitLine = false
    nearest := 1.72
    for i in 0..walls.len {
        a := walls[i].front
        b := walls[i].back
        door := zones[a].tag > 0 ? a : b
        core := !foreignMap && walls[i].matF == CORE && !hero.online
        leave := foreignMap && (walls[i].action == 11 || walls[i].action == 52 || walls[i].action == 51 || walls[i].action == 124)
        if !core && !leave && (door < 0 || zones[door].tag == 0 || zones[door].opening) {
            continue
        }
        d := distanceToLine(hero.p, i)
        if d >= nearest {
            continue
        }
        mid := plus(walls[i].p, mul(walls[i].v, 0.5))
        if dot(dir(hero.yaw), unit(minus(mid, hero.p))) < 0.08 && d > 0.65 {
            continue
        }
        if !visible(hero.p, plus(mid, mul(unit(minus(hero.p, mid)), 0.035)), hero.feet + 0.55, hero.feet + 0.55) {
            continue
        }
        nearest = d
        useZone = door
        usingCore = core
        exitLine = leave
    }
    if usingCore {
        prompt = "[E]  RESTART RELAY"
        if use {
            hero.online = true
            notify("RELAY ONLINE  /  REACH EXTRACTION", 180)
            effect(SWITCH)
        }
    } else if exitLine {
        prompt = "[E]  EXTRACT"
        if use {
            mode = WON
        }
    } else if useZone >= 0 {
        tag := zones[useZone].tag
        if tag == 2 && !hero.fuse {
            prompt = "LOCKED  /  FIND CYAN FUSE"
        }
        else if tag == 3 && !hero.online {
            prompt = "LOCKED  /  RESTART RELAY"
        }
        else {
            prompt = tag == 4 ? "[E]  REMOVE GRILLE" : "[E]  OPEN DOOR"
            if use {
                zones[useZone].opening = true
                effect(HATCH)
                if tag == 4 {
                    hero.secret = true
                    notify("SECRET  /  MAINTENANCE VAULT")
                }
            }
        }
    }
    if !foreignMap && hero.online && dist(hero.p, extraction) < 1.02 {
        mode = WON
        effect(ITEM)
    }
}

fun stepPlayer(input: Input) {
    hero.yaw = wrapAngle(hero.yaw + input.turn)
    hero.pitch = clampf(hero.pitch + input.look, -85.0, 85.0)
    hero.sway = lerp(hero.sway, clampf(input.turn * 175.0 + input.strafe * 3.0, -11.0, 11.0), 0.28)
    face := dir(hero.yaw)
    axis := plus(mul(face, input.forward), mul(perp(face), input.strafe))
    speed := (input.fast ? 5.2 : 3.45) * (zones[hero.zone].floor == WATER ? 0.76 : 1.0)
    target := mul(unit(axis), speed)
    hero.speed = plus(mul(hero.speed, 0.69), mul(target, 0.31))
    last := hero.p
    hero.p = slide(last, mul(hero.speed, STEP), hero.zone, 0.205, -1)
    hero.zone = locate(hero.p)
    zones[hero.zone].seen = true
    hero.feet = approach(hero.feet, zones[hero.zone].low, 0.034)
    moved := dist(last, hero.p)
    hero.bob += moved * 3.85
    hero.movement = lerp(hero.movement, minf(1.0, moved * 21.0), 0.18)
    if footTimer > 0 {
        footTimer -= 1
    }
    if moved > 0.02 && footTimer == 0 {
        footTimer = input.fast ? 17 : 22
        effect(STEP_FX, 0.27)
    }
    if hero.cooldown > 0 {
        hero.cooldown -= 1
    }
    hero.flash = maxf(0.0, hero.flash - 0.23)
    hero.recoil *= 0.82
    hero.mark = maxf(0.0, hero.mark - 0.083)
    hero.hurt *= 0.92
    hero.swap = maxf(0.0, hero.swap - 0.076)
    if input.change {
        weapon(3 - hero.weapon)
    }
    if input.gun > 0 {
        weapon(input.gun)
    }
    if input.fire && hero.cooldown == 0 {
        shoot()
    }
    interaction(input.use)
}
