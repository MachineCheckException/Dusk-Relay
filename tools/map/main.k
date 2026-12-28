// Compile the original relay station to classic little-endian WAD records.
// One drawing unit is 64 map units. North is up on this plan.
import "std:os"
import "std:fmt"

const NX = 48
const NY = 36

struct Room {
    low, high, lux, tag: int
    ground, roof, trim: string
}

rooms: list[Room]
cells: int[NX * NY]
solids: string[NX * NY]
points: string
lines: string
sides: string
sectors: string
things: string
payload: string
directory: string

fun put16(s: *string, value: int) {
    s.push(u8(value & 255))
    s.push(u8((value >> 8) & 255))
}

fun put32(s: *string, value: int) {
    put16(*s, value)
    put16(*s, value >> 16)
}

fun name8(s: *string, name: &string) {
    if name.len > 8 {
        panic("lump name too long")
    }
    s.push(name)
    for _ in name.len..8 {
        s.push(u8(0))
    }
}

fun lump(name, data: &string) {
    put32(*directory, 12 + payload.len)
    put32(*directory, data.len)
    name8(*directory, name)
    payload.push(data)
}

fun room(x, y, w, h, low, high, lux: int, floor, ceiling, trim: &string, tag: int = 0) {
    index := rooms.len
    rooms.push(Room{low, high, lux, tag, floor.clone(), ceiling.clone(), trim.clone()})
    for j in y..y + h {
        for i in x..x + w {
            cells[j * NX + i] = index
        }
    }
    put16(*sectors, low)
    put16(*sectors, high)
    name8(*sectors, floor)
    name8(*sectors, ceiling)
    put16(*sectors, lux)
    put16(*sectors, 0)
    put16(*sectors, tag)
}

fun block(x, y, w, h: int, face: &string) {
    for j in y..y + h {
        for i in x..x + w {
            cells[j * NX + i] = -1
            solids[j * NX + i] = face.clone()
        }
    }
}

fun place(x, y: f64, kind: int, angle: int = 0) {
    put16(*things, int(x * 64.0))
    put16(*things, -int(y * 64.0))
    put16(*things, angle)
    put16(*things, kind)
    put16(*things, 7)
}

fun side(index: int, name: &string) {
    put32(*sides, 0)
    for _ in 0..3 {
        name8(*sides, name)
    }
    put16(*sides, index)
}

fun edge(x, y, dx, dy, a, b: int) {
    f := cells[a]
    g := cells[b]
    if f == g {
        return
    }
    if f < 0 {
        edge(x + dx, y + dy, -dx, -dy, b, a)
        return
    }
    mat := rooms[f].trim.clone()
    if g < 0 && solids[b].len > 0 {
        mat = solids[b].clone()
    } else if g >= 0 {
        if rooms[g].tag > 0 {
            mat = rooms[g].trim.clone()
        }
        else if rooms[f].tag == 0 {
            mat = "RIM"
        }
    }
    v := points.len / 4
    put16(*points, x * 64)
    put16(*points, -y * 64)
    put16(*points, (x + dx) * 64)
    put16(*points, -(y + dy) * 64)
    put16(*lines, v)
    put16(*lines, v + 1)
    put16(*lines, g < 0 ? 1 : 4)
    put32(*lines, 0)
    put16(*lines, sides.len / 30)
    side(f, &mat)
    put16(*lines, g < 0 ? 65535 : sides.len / 30)
    if g >= 0 {
        side(g, &mat)
    }
}

fun station() {
    // Landing gallery and the open spillway.
    room(2, 14, 7, 7, 0, 112, 166, "STEEL", "ROOF", "WALL")
    room(7, 14, 1, 7, 0, 98, 212, "GRATE", "LAMPS", "RIB")
    block(6, 14, 1, 2, "TEAL")
    block(6, 19, 1, 2, "TEAL")
    block(8, 14, 1, 2, "RIB")
    block(8, 19, 1, 2, "RIB")
    block(1, 17, 1, 1, "NINE")
    room(9, 11, 16, 13, 0, 142, 223, "STONE", "F_SKY1", "WALL")
    room(9, 16, 16, 3, 0, 142, 235, "STRIPE", "F_SKY1", "WALL")
    room(14, 11, 3, 13, 0, 142, 230, "STRIPE", "F_SKY1", "WALL")
    room(12, 12, 2, 4, -10, 142, 216, "WATER", "F_SKY1", "TEAL")
    room(17, 19, 3, 4, -10, 142, 216, "WATER", "F_SKY1", "TEAL")
    block(10, 10, 4, 1, "CLIFF")
    block(17, 10, 6, 1, "CLIFF")
    block(9, 24, 5, 1, "CLIFF")
    block(19, 24, 5, 1, "CLIFF")
    block(25, 11, 1, 4, "CLIFF")
    block(25, 20, 1, 4, "CLIFF")
    block(11, 14, 1, 1, "BOX")
    block(11, 20, 2, 2, "BOX")
    block(18, 14, 2, 2, "TEAL")
    block(18, 19, 1, 2, "RIB")
    block(21, 12, 1, 2, "BOX")
    block(21, 21, 1, 2, "BOX")
    block(23, 15, 2, 1, "RIB")
    block(23, 19, 2, 1, "RIB")
    block(22, 14, 1, 1, "NINE")
    block(22, 20, 1, 1, "TEAL")
    // Service wing. A skylight over the fuse, a second way out on the left.
    room(14, 10, 3, 1, 0, 0, 162, "GRATE", "ROOF", "DOOR", 1)
    room(12, 3, 10, 7, 0, 114, 167, "STEEL", "ROOF", "PIPE")
    room(14, 6, 4, 4, 9, 125, 196, "STEEL", "LAMPS", "TEAL")
    room(15, 4, 4, 3, 18, 155, 242, "GRATE", "F_SKY1", "RIB")
    room(7, 5, 5, 3, 0, 85, 154, "GRATE", "ROOF", "TEAL")
    room(7, 8, 3, 5, 0, 85, 180, "GRATE", "ROOF", "PIPE")
    room(9, 11, 1, 2, 0, 90, 187, "STEEL", "LAMPS", "RIB")
    block(13, 5, 1, 2, "RIB")
    block(19, 6, 1, 2, "TEAL")
    block(16, 2, 1, 1, "NINE")
    block(15, 2, 1, 1, "RIB")
    block(17, 2, 1, 1, "RIB")
    // Optional maintenance vault.
    room(15, 24, 2, 1, 0, 0, 124, "GRATE", "ROOF", "VENT", 4)
    room(13, 25, 7, 5, 0, 91, 150, "GRATE", "ROOF", "WALL")
    room(14, 27, 5, 2, 8, 106, 192, "STEEL", "LAMPS", "TEAL")
    block(17, 26, 1, 1, "BOX")
    // Locked causeway; red machinery surrounds the reset console.
    room(25, 16, 1, 3, 0, 0, 171, "GRATE", "ROOF", "LOCK", 2)
    room(26, 16, 3, 3, 0, 87, 136, "GRATE", "LAMPS", "PIPE")
    room(29, 11, 10, 13, 0, 141, 160, "STEEL", "ROOF", "PIPE")
    room(30, 12, 8, 11, 8, 146, 183, "GRATE", "ROOF", "WALL")
    room(32, 15, 4, 5, 17, 177, 229, "STRIPE", "F_SKY1", "TEAL")
    block(34, 17, 1, 1, "CORE")
    block(31, 14, 1, 2, "RIB")
    block(31, 19, 1, 2, "RIB")
    block(36, 14, 1, 2, "TEAL")
    block(36, 19, 1, 2, "TEAL")
    block(32, 11, 1, 1, "BOX")
    block(33, 23, 1, 1, "BOX")
    block(38, 15, 1, 1, "RIB")
    block(38, 19, 1, 1, "RIB")
    room(39, 16, 1, 3, 0, 0, 208, "GRATE", "ROOF", "EXIT", 3)
    room(40, 15, 5, 5, 0, 103, 226, "STRIPE", "LAMPS", "TEAL")
    block(45, 17, 1, 1, "NINE")
    place(4.5, 17.5, 1)
    // 30xx = sentries, 20xx = supplies, 90xx = mission and dressing.
    place(13.5, 16.75, 3001)
    place(20.5, 18.75, 3001)
    place(19.25, 12.5, 3002)
    place(9.0, 6.4, 3001)
    place(15.7, 7.8, 3001)
    place(20.5, 5.25, 3002)
    place(18.5, 27.5, 3001)
    place(30.8, 17.1, 3001)
    place(32.5, 13.3, 3002)
    place(35.1, 21.5, 3002)
    place(37.15, 17.5, 3001)
    place(17.25, 5.25, 9001)
    place(34.5, 17.5, 9002)
    place(43.2, 17.5, 9003)
    place(7.5, 18.5, 2007)
    place(10.0, 22.0, 2012)
    place(13.4, 8.35, 2007)
    place(20.7, 8.0, 2012)
    place(16.0, 28.0, 2019)
    place(14.5, 28.0, 2008)
    place(22.8, 17.5, 2001)
    place(23.5, 21.7, 2007)
    place(30.0, 12.1, 2008)
    place(30.5, 22.5, 2012)
    place(37.2, 12.6, 2007)
    place(10.2, 15.2, 9004)
    place(10.2, 19.8, 9004)
    place(17.65, 13.1, 9004)
    place(23.25, 14.4, 9004)
    place(21.3, 19.6, 2035)
    place(14.2, 21.8, 2035)
    place(18.7, 8.3, 2035)
    place(33.7, 13.4, 2035)
    place(36.8, 21.8, 2035)
    place(7.3, 15.5, 9005)
    place(7.3, 19.5, 9005)
    place(14.45, 9.5, 9005)
    place(16.55, 9.5, 9005)
    place(26.4, 16.35, 9005)
    place(26.4, 18.65, 9005)
}

fun main() -> void or string {
    for i in 0..NX * NY {
        cells[i] = -1
    }
    station()
    for y in 1..NY - 1 {
        for x in 1..NX - 1 {
            i := y * NX + x
            edge(x, y, 0, 1, i - 1, i)
            edge(x, y, 1, 0, i, i - NX)
        }
    }
    palette := os.read_file("assets/base.lmp")?
    lump("PLAYPAL", &palette)
    lump("RELAY01", "")
    lump("THINGS", &things)
    lump("LINEDEFS", &lines)
    lump("SIDEDEFS", &sides)
    lump("VERTEXES", &points)
    lump("SEGS", "")
    lump("SSECTORS", "")
    lump("NODES", "")
    lump("SECTORS", &sectors)
    lump("REJECT", "")
    lump("BLOCKMAP", "")
    wad := "PWAD".clone()
    put32(*wad, directory.len / 16)
    put32(*wad, 12 + payload.len)
    wad.push(&payload)
    wad.push(&directory)
    os.write_file("assets/relay.wad", &wad)?
    fmt.println("RELAY01: {rooms.len} sectors, {lines.len / 14} lines, {things.len / 10} things")
    return ok
}
