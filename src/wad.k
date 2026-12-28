// Classic IWAD/PWAD directory and map records. Indexes are validated before
// decoding; unlike a native struct cast this also works on unaligned data.
import "std:os"
import "std:fmt"

struct Lump {
    at, size: int
    name: string
    next: int
}

wad: string
lumps: list[Lump]
buckets: list[int]
materialIds: map[string, int]
textureDefs: map[string, int]
textureCount: int
patchNames: int
patchCount: int

fun le16(at: int) -> int = int(wad[at]) | (int(wad[at + 1]) << 8)

fun signed16(at: int) -> int {
    n := le16(at)
    return n >= 32768 ? n - 65536 : n
}

fun le32(at: int) -> int = le16(at) | (le16(at + 2) << 16)

fun wadName(at: int) -> string {
    value: string
    for i in 0..8 {
        c := wad[at + i]
        if c == 0 {
            break
        }
        value.push(c >= 'a' && c <= 'z' ? u8(int(c) - 32) : c)
    }
    return value
}

// Adapted from W_LumpNameHash, W_GenerateHashTable and W_CheckNumForName
// in DoomGeneric w_wad.c. Copyright 1993-1996 id Software, Inc. and
// 2005-2014 Simon Howard. GPL-2.0-or-later. Index links replace C pointers.
fun nameHash(name: &string) -> int {
    h := 5381
    for i in 0..mini(8, name.len) {
        v := int(name[i])
        if v == 0 {
            break
        }
        if v >= 'a' && v <= 'z' {
            v -= 32
        }
        h = ((h << 5) ^ h ^ v) & 0xffffffff
    }
    return h
}

fun findLump(name: &string) -> int {
    if buckets.len == 0 {
        return -1
    }
    i := buckets[nameHash(name) % buckets.len]
    for i >= 0 {
        if lumps[i].name.len == name.len {
            equal := true
            for j in 0..name.len {
                v := int(name[j])
                if v >= 'a' && v <= 'z' {
                    v -= 32
                }
                if v != int(lumps[i].name[j]) {
                    equal = false
                    break
                }
            }
            if equal {
                return i
            }
        }
        i = lumps[i].next
    }
    return -1
}

fun openWad(path: &string) -> void or string {
    data := os.read_file(path, 268435456)?
    if data.len < 12 || (data[0..4] != "IWAD" && data[0..4] != "PWAD") {
        return fail "{path}: missing IWAD/PWAD header"
    }
    wad = data.take()
    lumps.clear()
    buckets.clear()
    materialIds.clear()
    textureDefs.clear()
    textureCount = FIRST_WAD
    patchNames = 0
    patchCount = 0
    n := le32(4)
    offset := le32(8)
    if n < 1 || n > 131072 || offset < 12 || offset + n * 16 > wad.len {
        return fail "{path}: invalid WAD directory"
    }
    for _ in 0..n {
        buckets.push(-1)
    }
    for i in 0..n {
        at := offset + 16 * i
        start := le32(at)
        size := le32(at + 4)
        if size > 0 && start + size > wad.len {
            return fail "{path}: lump {i} out of bounds"
        }
        name := wadName(at + 8)
        index := nameHash(&name) % n
        lumps.push(Lump{start, size, name.take(), buckets[index]})
        buckets[index] = i
    }
    paletteReady = false
    pal := findLump("PLAYPAL")
    if pal >= 0 && lumps[pal].size >= 768 {
        for i in 0..256 {
            a := lumps[pal].at + i * 3
            palette[i] = rgb(int(wad[a]), int(wad[a + 1]), int(wad[a + 2]))
        }
    }
    names := findLump("PNAMES")
    if names >= 0 && lumps[names].size >= 4 {
        count := le32(lumps[names].at)
        if count <= 65536 && 4 + count * 8 <= lumps[names].size {
            patchNames = lumps[names].at + 4
            patchCount = count
        }
    }
    for table in & {"TEXTURE1", "TEXTURE2"} {
        id := findLump(table)
        if id < 0 || lumps[id].size < 4 {
            continue
        }
        start := lumps[id].at
        size := lumps[id].size
        count := le32(start)
        if count > 32768 || count * 4 + 4 > size {
            continue
        }
        for i in 0..count {
            a := le32(start + 4 + i * 4)
            if a + 22 > size {
                continue
            }
            if a + 22 + 10 * le16(start + a + 20) > size {
                continue
            }
            textureDefs[wadName(start + a)] = start + a
        }
    }
    return ok
}

fun decodeFlat(id, slot: int) -> bool {
    if id < 0 || lumps[id].size != 4096 {
        return false
    }
    start := lumps[id].at
    for n in 0..4096 {
        tiles[slot * 4096 + n] = palette[int(wad[start + n])]
    }
    return true
}

// Patches store runs of nontransparent pixels by column. Resample to the
// engine's 64-square material cache once, never during a frame.
fun decodeWall(at, slot: int) -> bool {
    if at < 0 {
        return false
    }
    w := le16(at + 12)
    h := le16(at + 14)
    count := le16(at + 20)
    if w < 1 || w > 2048 || h < 1 || h > 2048 || count > 128 {
        return false
    }
    for i in 0..4096 {
        tiles[slot * 4096 + i] = 0x1b2024
    }
    texWide[slot] = w
    texHigh[slot] = h
    written := false
    budget := 65536
    for part in 0..count {
        entry := at + 22 + 10 * part
        ox := signed16(entry)
        oy := signed16(entry + 2)
        index := le16(entry + 4)
        if index >= patchCount {
            continue
        }
        id := findLump(wadName(patchNames + index * 8))
        if id < 0 || lumps[id].size < 8 {
            continue
        }
        base := lumps[id].at
        end := base + lumps[id].size
        pw := le16(base)
        if base + 8 + 4 * pw > end {
            continue
        }
        for x in 0..64 {
            src := x * w / 64 - ox
            if src < 0 || src >= pw {
                continue
            }
            pos := base + le32(base + 8 + 4 * src)
            top := -1
            for pos + 3 < end && wad[pos] != 255 {
                budget -= 1
                if budget < 0 {
                    return false
                }
                dy := int(wad[pos])
                top = dy <= top ? top + dy : dy
                len := int(wad[pos + 1])
                if pos + 4 + len > end {
                    break
                }
                for y in 0..64 {
                    row := y * h / 64 - oy - top
                    if row >= 0 && row < len {
                        tiles[slot * 4096 + y * 64 + x] = palette[int(wad[pos + 3 + row])]
                        written = true
                    }
                }
                pos += 4 + len
            }
        }
    }
    return written
}

fun texture(name: &string, flat: bool) -> int {
    if !foreignMap {
        switch name {
        case "WALL":
            return WALL
        case "TEAL":
            return TEAL
        case "RIB":
            return RIB
        case "BOX":
            return BOX
        case "PIPE":
            return PIPE
        case "NINE":
            return NINE
        case "CORE":
            return CORE
        case "DOOR":
            return DOOR
        case "LOCK":
            return LOCK
        case "EXIT":
            return EXIT
        case "VENT":
            return VENT
        case "CLIFF":
            return CLIFF
        case "RIM":
            return RIM
        case "STEEL":
            return STEEL
        case "STONE":
            return STONE
        case "GRATE":
            return GRATE
        case "WATER":
            return WATER
        case "STRIPE":
            return STRIPE
        case "ROOF":
            return ROOF
        case "LAMPS":
            return LAMPS
        }
    }
    fallback := flat ? STEEL : WALL
    if name == "-" || name.len == 0 || name == "F_SKY1" {
        return fallback
    }
    key := flat ? "F{name}" : "W{name}"
    cached := materialIds.get(&key) or -1
    if cached >= 0 {
        return cached
    }
    if textureCount >= MAX_TEX {
        return fallback
    }
    slot := textureCount
    valid := flat ? decodeFlat(findLump(name), slot) : decodeWall(textureDefs.get(name) or -1, slot)
    if valid {
        textureCount += 1
        materialIds[key.take()] = slot
        return slot
    }
    materialIds[key.take()] = fallback
    return fallback
}

fun record(marker: int, name: &string, stride: int) -> int or string {
    for i in marker + 1..mini(lumps.len, marker + 12) {
        if i > marker + 1 && lumps[i].name == "THINGS" {
            break
        }
        if lumps[i].name == name {
            size := lumps[i].size
            if size < stride || size % stride != 0 || size / stride > 65535 {
                return fail "{name}: invalid classic map record size"
            }
            return ok i
        }
    }
    return fail "map lacks {name}"
}

fun vertex(at: int) -> Vec = vec(f64(signed16(at)) / 64.0, -f64(signed16(at + 2)) / 64.0)

fun wallMat(at: int, slot: int) -> int {
    if foreignMap && slot != 0 {
        panel := wadName(at + slot)
        if panel != "-" {
            return texture(&panel, false)
        }
    }
    name := wadName(at + 20)
    if name == "-" {
        name = wadName(at + 4)
    }
    if name == "-" {
        name = wadName(at + 12)
    }
    return texture(&name, false)
}

fun readMap(label: &string, external: bool) -> void or string {
    marker := findLump(label)
    if marker < 0 {
        return fail "map {label} not found"
    }
    foreignMap = external
    things := record(marker, "THINGS", 10)?
    lines := record(marker, "LINEDEFS", 14)?
    sides := record(marker, "SIDEDEFS", 30)?
    verts := record(marker, "VERTEXES", 4)?
    sectors := record(marker, "SECTORS", 26)?
    zones.clear()
    walls.clear()
    spawns.clear()
    rowEdges.clear()
    for i in 0..1025 {
        rows[i] = -1
    }
    for n in 0..lumps[sectors].size / 26 {
        at := lumps[sectors].at + n * 26
        low := f64(signed16(at)) / 64.0
        high := f64(signed16(at + 2)) / 64.0
        roof := wadName(at + 12)
        tag := external ? 0 : le16(at + 24)
        if external && high <= low {
            tag = 1
        }
        zones.push(Sector{low: low, high: high, stop: low + 1.55,
            floor: texture(wadName(at + 4), true), roof: texture(&roof, true),
            light: clampi(signed16(at + 20), 50, 250), tag: tag, head: -1, sky: roof == "F_SKY1"})
    }
    for n in 0..lumps[lines].size / 14 {
        at := lumps[lines].at + n * 14
        a := le16(at)
        b := le16(at + 2)
        f := le16(at + 10)
        g := le16(at + 12)
        if maxi(a, b) >= lumps[verts].size / 4 || f >= lumps[sides].size / 30 ||
        (g != 65535 && g >= lumps[sides].size / 30) {
            return fail "LINEDEFS: invalid vertex or side on line {n}"
        }
        p := vertex(lumps[verts].at + 4 * a)
        q := vertex(lumps[verts].at + 4 * b)
        d := minus(q, p)
        if length(d) < 0.00001 {
            continue
        }
        fs := lumps[sides].at + 30 * f
        gs := g == 65535 ? fs : lumps[sides].at + 30 * g
        front := le16(fs + 28)
        back := g == 65535 ? -1 : le16(gs + 28)
        if maxi(front, back) >= zones.len {
            return fail "SIDEDEFS: bad sector on line {n}"
        }
        if front == back {
            continue
        }
        index := walls.len
        walls.push(Wall{p: p, v: d, len: length(d), front: front, back: back,
            nextF: zones[front].head, nextB: back < 0 ? -1 : zones[back].head,
            matF: wallMat(fs, 0), matB: wallMat(gs, 0),
            upperF: wallMat(fs, 4), upperB: wallMat(gs, 4), lowerF: wallMat(fs, 12), lowerB: wallMat(gs, 12),
            vertF: signed16(fs + 2), vertB: signed16(gs + 2), offsetF: signed16(fs), offsetB: signed16(gs),
            flags: le16(at + 4), action: le16(at + 6)})
        zones[front].head = index
        if back >= 0 {
            zones[back].head = index
        }
        if d.y != 0.0 {
            for j in floori(minf(p.y, q.y)) + 512..floori(maxf(p.y, q.y)) + 513 {
                if rowEdges.len > 2000000 {
                    return fail "too many spatial links"
                }
                rowEdges.push(RowEdge{index, rows[j]})
                rows[j] = rowEdges.len - 1
            }
        }
    }
    tree.clear()
    leafZone.clear()
    if external && !classicTree(marker, lines, sides) {
        tree.clear()
        leafZone.clear()
    }
    found := false
    for n in 0..lumps[things].size / 10 {
        at := lumps[things].at + 10 * n
        kind := le16(at + 6)
        p := vertex(at)
        degrees := signed16(at + 4)
        if kind == 1 && !found {
            spawnPoint = p
            spawnAngle = -f64(degrees) * PI / 180.0
            found = true
        } else if !external || ((le16(at + 8) & 2) != 0 && (le16(at + 8) & 16) == 0) {
            spawns.push(Spawn{p, kind, degrees})
        }
    }
    if !found || locate(spawnPoint) < 0 {
        return fail "{label}: missing or invalid start"
    }
    fmt.println("{label} / {zones.len} sectors / {walls.len} edges / {spawns.len} objects / {textureCount-FIRST_WAD} WAD materials / {tree.len} nodes")
    return ok
}
