import "std:os"
import "std:fmt"
import "std:strings"

fun main(args: list[string]) -> void or string {
    if args.len == 3 && args[1] == "--icon" {
        makeSprites()
        return icon(&args[2])
    }
    sensitivity = 0.0025
    folder := os.path_dir(args[0])
    path := os.path_join(folder, "../assets/relay.wad")
    if !os.exists(&path) {
        path = os.path_join(folder, "../Resources/relay.wad")
    }
    if !os.exists(&path) {
        path = "assets/relay.wad"
    }
    labelName, dump: string
    external, test, smoke, bench, play, full, inspect: bool
    n := 1
    for n < args.len {
        arg := &args[n]
        switch arg {
        case "--indexed":
            indexed = true
        case "--test":
            test = true
        case "--bench":
            bench = true
        case "--smoke":
            smoke = true
        case "--mute":
            muted = true
        case "--play":
            play = true
        case "--fullscreen":
            full = true
        case "--inspect":
            inspect = true
        case "--help", "-h":
            fmt.println("Dusk Relay  |  --play --mute --indexed --fullscreen --sensitivity 0.0025")
            fmt.println("--wad FILE [--map NAME] [--inspect]  |  --shots DIR --bench --test --smoke")
            return ok
        case "--shots", "--wad", "--map", "--sensitivity":
            n += 1
            if n == args.len {
                return fail "{arg} expects a value"
            }
            if arg == "--shots" {
                dump = args[n].clone()
            }
            if arg == "--wad" {
                path = args[n].clone()
                external = true
            }
            if arg == "--map" {
                labelName = args[n].clone()
            }
            if arg == "--sensitivity" {
                sensitivity = strings.parse_float(&args[n])?
                if !(sensitivity >= 0.0001 && sensitivity <= 0.03) {
                    return fail "sensitivity: 0.0001..0.03"
                }
            }
        default:
            if !strings.starts(arg, "-psn_") {
                return fail "unknown option: {arg}"
            }
        }
        n += 1
    }
    initRenderer()
    font()
    makeSprites()
    // External PWADs may rely on a separately supplied palette.
    for i in 0..256 {
        palette[i] = rgb(i, i, i)
    }
    if external {
        base := os.path_join(folder, "../assets/relay.wad")
        if !os.exists(&base) {
            base = os.path_join(folder, "../Resources/relay.wad")
        }
        if os.exists(&base) {
            openWad(&base)?
        }
    }
    openWad(&path)?
    if labelName.len == 0 {
        if findLump("RELAY01") >= 0 {
            labelName = "RELAY01"
        }
        else if findLump("E1M1") >= 0 {
            labelName = "E1M1"
        }
        else {
            labelName = "MAP01"
        }
    }
    readMap(&labelName, external && labelName != "RELAY01")?
    startRound()
    if inspect {
        return ok
    }
    if test {
        return selfTest()
    }
    if bench {
        benchmark()
        return ok
    }
    if dump.len > 0 {
        return captures(&dump)
    }
    if !play {
        mode = TITLE
    }
    return interactive(smoke, full)
}
