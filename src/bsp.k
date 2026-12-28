// Adaptation of DoomGeneric R_PointOnSide and R_PointInSubsector from
// r_main.c, id Software 1993-1996 and Simon Howard 2005-2014.
// GPL-2.0-or-later. Y is down here.
// Classic nodes have 16-bit children and a high bit for leaf references.
struct Partition {
    p, v: Vec
    front, back: int
}

tree: list[Partition]
leafZone: list[int]

fun partitionSide(p: Vec, node: Partition) -> int {
    if node.v.x == 0.0 {
        if p.x <= node.p.x {
            return node.v.y < 0.0 ? 1 : 0
        }
        return node.v.y > 0.0 ? 1 : 0
    }
    if node.v.y == 0.0 {
        if p.y >= node.p.y {
            return node.v.x < 0.0 ? 1 : 0
        }
        return node.v.x > 0.0 ? 1 : 0
    }
    return cross(node.v, minus(p, node.p)) > 0.0 ? 0 : 1
}

fun bspLocate(p: Vec) -> int {
    if tree.len == 0 {
        return leafZone.len == 1 ? leafZone[0] : -1
    }
    i := tree.len - 1
    for _ in 0..256 {
        if i >= 32768 {
            return leafZone[i - 32768]
        }
        node := tree[i]
        i = partitionSide(p, node) == 0 ? node.front : node.back
    }
    return -1
}

fun classicTree(marker, lines, sides: int) -> bool {
    segs, leaves, nodes := -1, -1, -1
    for i in marker + 1..mini(lumps.len, marker + 11) {
        switch lumps[i].name {
        case "SEGS":
            segs = i
        case "SSECTORS":
            leaves = i
        case "NODES":
            nodes = i
        }
    }
    if segs < 0 || leaves < 0 || nodes < 0 {
        return false
    }
    n := lumps[nodes].size / 28
    m := lumps[leaves].size / 4
    if n > 32768 || m > 32768 || m < 1 || lumps[segs].size % 12 != 0 ||
    lumps[leaves].size % 4 != 0 || lumps[nodes].size % 28 != 0 {return false}
    for i in 0..m {
        a := lumps[leaves].at + i * 4
        count := le16(a)
        start := le16(a + 2)
        if count == 0 || start + count > lumps[segs].size / 12 {
            return false
        }
        seg := lumps[segs].at + 12 * start
        index := le16(seg + 6)
        side := le16(seg + 8)
        if index >= lumps[lines].size / 14 || side > 1 {
            return false
        }
        s := le16(lumps[lines].at + 14 * index + 10 + 2 * side)
        if s >= lumps[sides].size / 30 {
            return false
        }
        sector := le16(lumps[sides].at + 30 * s + 28)
        if sector >= zones.len {
            return false
        }
        leafZone.push(sector)
    }
    for i in 0..n {
        a := lumps[nodes].at + 28 * i
        f := le16(a + 24)
        b := le16(a + 26)
        // Children must precede parents. Reject cycles and dangling leaves.
        if (f < 32768 ? f >= i : f - 32768 >= m) || (b < 32768 ? b >= i : b - 32768 >= m) {
            return false
        }
        tree.push(Partition{vertex(a), vertex(a + 4), f, b})
    }
    return n > 0 || m == 1
}
