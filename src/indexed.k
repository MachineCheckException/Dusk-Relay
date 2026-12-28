// Indexed presentation for PLAYPAL data, alongside the full-color renderer.
// The final expansion corresponds to DoomGeneric i_video.c cmap_to_fb
// (id Software, 1993-1996, GPL-2.0-or-later). Here SDL scales the RGB buffer.
indexed: bool
paletteReady: bool
lookup: u8[32768]
indexedFrame: u8[W * H]

fun makeLookup() {
    for k in 0..32768 {
        r := (k >> 10) * 8 + 4
        g := ((k >> 5) & 31) * 8 + 4
        b := (k & 31) * 8 + 4
        best := 1000000
        index := 0
        for j in 0..256 {
            c := palette[j]
            dr := r - red(c)
            dg := g - green(c)
            db := b - blue(c)
            score := 3 * dr * dr + 5 * dg * dg + 2 * db * db
            if score < best {
                best = score
                index = j
            }
        }
        lookup[k] = u8(index)
    }
    paletteReady = true
}

fun presentPalette() {
    if !paletteReady {
        makeLookup()
    }
    for y in 0..H {
        for x in 0..W {
            k := y * W + x
            c := int(pixels[k])
            lift := ((x ^ y) & 1) * 8 - 4
            i := (clampi(red(c) + lift, 0, 255) >> 3) * 1024 +
            (clampi(green(c) + lift, 0, 255) >> 3) * 32 + (clampi(blue(c) + lift, 0, 255) >> 3)
            indexedFrame[k] = lookup[i]
        }
    }
    for k in 0..W * H {
        pixels[k] = u32(palette[int(indexedFrame[k])])
    }
}
