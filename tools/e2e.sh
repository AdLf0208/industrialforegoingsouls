#!/usr/bin/env bash
# In-game check for Industrial Foregoing: Souls 0.2.3 — the one soul economy, its efficiency
# augment, its waterlogging, and the parent laser machinery's use of its ore recipe.
#
# The Soul Laser Base seats `industrialforegoing:blue_laser_lens` in its catalyst slot and, with a
# warden inside the box above it, turns 20 ticks into 4 damage and 2 souls; the Soul Pipe pulls 4 a
# tick out of it into a network of 4 souls a pipe; the Soul Surge spends one soul on 300 accelerated
# ticks and random-ticks the block it is mounted on four times at a 3% chance a tick, while it is not
# powered.
#
# The differential this scenario turns over is the lens: **with it the machine makes souls, without it
# it makes none** — the same machine, the same warden, 60 ticks each — which is the gate the whole mod
# hangs on (`catalyst.getStackInSlot(0).getItem().equals(ModuleCore.LASER_LENS[11].get())`). The
# surge's differential is the control crop: `random_tick_speed 0` means nothing grows on its own, so a
# wheat that grew did so because the surge random-ticked it.
#
# Every mod command is typed with `ctl chat "/cmd"` because `ctl command` runs the console path and
# bypasses the native `perform_command` hook.
#
# Phase R proves the waterlogging upstream's `SimpleWaterloggedBlock` gives both the pipe and the
# surge: the state is declared (`waterlogged`), the engine reads water from it, and the block's own
# click fills and drains it with a bucket — the interface itself is a template's, which a content
# block cannot attach (`notes.md` §3 has the measurement).
#
# Phase S proves the laser base's **menu and screen** (0.2.4): a plain right-click opens a menu type
# this package declares, with the catalyst at slot 300 and Titanium's two augment slots at 301/302,
# and the menu's three data slots carry the tank and the bar. The differential is a vanilla barrel
# beside it (27 chest slots the same click opens), and `SELFTEST=screen` asserts the base opens **no**
# menu, which must fail against this package.
#
# Phase S2 proves the screen's **drawing** (0.2.8): the tank bar and the progress arrow are drawn as
# geometry whose fill widths are the menu's data slots, and a screenshot of the open menu is counted
# by colour (tools/parse_gui.py), the 4x4 marker carrying the GUI scale. The tank is set exactly by
# the operator command and asserted empty then half; `SELFTEST=gui` asserts the half tank drew no
# fill, which must fail against this package.
#
# Phase J proves the Soul Pipe's **shape and joins** (0.2.6): upstream's `SoulPipeBlock.connectsTo`
# joins a `SoulPipeBlock`/`SoulSurgeBlock` (its `pipe` state) and a soul handler (its `block` state),
# and this pin builds the shape from a `chorus_plant` template plus the
# `#industrialforegoingsouls:soul_connects` tag. One pipe reads `north=true, east=true` with a laser
# base north and a pipe east and `false` on the other four sides, the same pipe's north side next to
# `minecraft:stone` reads `north=false` (the differential), and the base's own state carries no pipe
# property. `SELFTEST=joins` asserts that north side is `false`, and must fail.
#
# The package is one flat `.hmod` (code and content together), so the game must be one the launcher
# built with it — no `--dev-mod`:
#
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) industrialforegoingsouls)"
#   build-slot.sh run --job W1-industrialforegoingsouls --port ports/industrialforegoingsouls \
#       --step e2e -- bash ports/industrialforegoingsouls/tools/e2e.sh
#
# The **control leg** is the same script on `GAME=$CONTROL_GAME`: the same Nightly, unmodified, with
# no `libindustrialforegoingsouls.so` and no `horizon-native-mods/industrialforegoingsouls/`. It fails
# at the first item assertion, which is what makes the modded run evidence.
#
# SELFTEST=1 flips phase B's "no lens, no souls" and SELFTEST=grow flips phase G's control crop (the
# unaccelerated wheat must have stayed at age 0); SELFTEST=augment asserts the plain bar's rate on a
# machine with the augment seated, and SELFTEST=laser asserts the parent's base yielded no echo
# shard. Each must FAIL against the 0.2.2 package, which is what makes the bearing leg evidence; a
# run that fails never reaches PASS.
#
# SELFTEST=carry is slice 3's own leg: phase P asserts that a machine broken with its lens and its
# efficiency addon comes back **empty** — souls 0, lens none — which must fail against a package
# that carries them. SELFTEST=replace inverts phase Q: a second lens must void the first one, which
# must fail against a package that hands it back. SELFTEST=waterlog inverts phase R: the water bucket
# must have left the pipe dry, which fails against a package whose click fills it.
#
# Phase T is 0.2.5's own leg: the package declares `config/industrialforegoingsouls/config.json`
# (`register_configs`), so the game writes the jar's twelve defaults there at startup, and a second
# launch — with the file replaced by `{"soul_storage": 500, "souls_per_operation": 5}` **before** it —
# makes the same machine read `souls 5/500` where the untuned first launch read 2 out of 1,350.
# SELFTEST=config asserts the untouched defaults on that tuned file, and must fail.
#
# SELFTEST=joins is 0.2.6's own: phase J's pipe beside the laser base must read `north=false`, which
# fails against a package whose `soul_connects` tag names the soul handler.
#
# Phase U is 0.2.9's own: the surge's `enabled` and five connection booleans are block states,
# written from its tick with `ServerHost::set_block_property` (which keeps the block entity). The
# state reads are asserted exactly, stone on the same sides is the differential, and the surge's
# bought ticks witness that the entity survived the writes. `SELFTEST=surge` asserts those writes
# dropped the counter, and must fail.
#
# Phase V is 0.2.10's own: `SoulPipeBlock.animateTick` rolls `SOUL_PIPES_PARTICLES` per direction
# and spawns a `SCULK_SOUL` along every axis the pipe joins at both ends. The config file is
# rewritten on disk (the engine polls it) to 1.0 and then 0.0, and the client's own per-type
# particle counter (`ctl state`'s `particles`, `ParticleEngine.made`) is asserted: it grows at 1.0
# and stands still at 0.0. Two frames are exported beside it for the visual review.
# `SELFTEST=particles` asserts the counter did not grow, and must fail.
#
# Phase W is 0.2.11's own: the comparator reads the tank through the pin's `analog_output`, whose
# `LevelHost` cannot resolve a block entity, so the machine's tick mirrors its strength and the
# Part reads the mirror back. Base -> comparator -> wire -> lamp: at 675 souls the wire's `power`
# is 7 (the formula's half tank) and the lamp is lit; an empty base and a drained one leave the
# wire at 0 and the lamp dark. `SELFTEST=comparator` asserts no signal at 675 and must fail.
set -Eeuo pipefail
export LC_ALL=C
[ -z "${IF_DEBUG:-}" ] || set -x

CLONE=${CLONE:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite}
# The port root: locally it is under the campaign clone; on a hosted runner the
# workspace root IS the port (gh-slice.sh prepare), so resolve from this script.
PORT=${PORT:-$(cd "$(dirname "$0")/.." && pwd)}
CTL=${CTL:-}
GAME=${GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/industrialforegoingsouls-e2e.sock}
SELFTEST=${SELFTEST:-0}
KEEP=${KEEP:-0}
# Where the screenshots go: the workflow exports this folder as the e2e-shots artifact
# (SHOT_DIR="$PWD/e2e-shots" in the template); a bare run keeps them in the scratch home.
SHOT_DIR=${SHOT_DIR:-}
WORLD=IndustrialForegoingSoulsE2E
# The machine stands here, in the End's void far from the central island.
X0=194
BASE_POS="$X0 101 0"
# The crop plots: A is accelerated by a surge, B is the control.
AX=202
BX=206
CY=102

[ -n "$CTL" ] || {
    echo "CTL is unset: eval \"\$(ports/tools/hosted workflow env (gh-slice.sh) industrialforegoingsouls)\"" >&2
    exit 1
}
[ -n "$GAME" ] || {
    echo "GAME is unset: the SDK package is compiled into the game by the launcher." >&2
    echo "  ports/tools/gh-slice.sh prepare (hosted) industrialforegoingsouls" >&2
    exit 1
}
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

# /tmp is a 7.5 GB tmpfs that has run full and killed legs; E2E_TMP is on /home.
TMP_ROOT=${E2E_TMP:-/home/adlf/.cache/horizon-e2e/scratch}
# The workflow's launcher data dir (the instance and versions live there); the
# scratch export below replaces XDG_DATA_HOME for the game itself.
HOSTED_DATA_HOME=${XDG_DATA_HOME:-}
HOSTED_CONFIG_HOME=${XDG_CONFIG_HOME:-}
mkdir -p "$TMP_ROOT"
SCRATCH=$(mktemp -d "$TMP_ROOT/industrialforegoingsouls-home.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" --timeout 180 "$@"; }
say() { ctl chat "/$1" >/dev/null; }
fail() {
    echo "FAIL: $*" >&2
    echo "  inventory: $(ctl inventory 2>/dev/null | jq -c '.counts' 2>/dev/null || true)" >&2
    ctl logs --lines 60 >&2 || true
    exit 1
}
on_error() { echo "FAIL: line $1: '$2' exited $?" >&2; ctl logs --lines 40 >&2 || true; }
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then echo "kept scratch: $SCRATCH" >&2; else rm -rf "$SCRATCH" 2>/dev/null || true; fi
    # A failing run restates its verdict at the very end: the FAIL line above is
    # often followed by the game-log dump, and the log gates read the tail.
    [ "$status" -eq 0 ] || echo "FAIL: the run ended with status $status" >&2
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD]
    local world=${1:-$WORLD}
    rm -f "$SOCK"
    cd "$SCRATCH"
    "$CTL" --socket "$SOCK" launch --game "$GAME" --world "$world" --seed 20261105 --creative \
        --offscreen --wait --resources "$RES" >/dev/null
    ctl wait-ready 120
    ctl wait 40
}

# One property of the state string `ctl block` returns. The properties are sorted, so the key asked
# for is not always the first one: split the bracket body on commas and match the name (the 0.2.3
# run found this the hard way — the old `sed` only ever answered for the first property, which
# `facing` and `age` happened to be).
block_prop() { # block_prop X Y Z PROPERTY
    ctl block "$1" "$2" "$3" | jq -r '.state // ""' \
        | tr -d ']' | tr ',' '\n' \
        | awk -F= -v k="$4" '{ sub(/^.*\[/, "", $1); if ($1 == k) print $2 }'
}
block_name() { ctl block "$1" "$2" "$3" | jq -r '.name // .block // empty'; }
held() { ctl inventory | jq -r --arg item "$1" '.counts[$item] // 0'; }

# The End's void at X0: a stone floor and clear air above it. The player is teleported first, so the
# chunks the fills touch are loaded.
arena() {
    ctl command "execute in minecraft:the_end run tp @s $((X0 - 6)).5 104 0.5" >/dev/null
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5 >/dev/null
        if [ "$(ctl block "$X0" 100 0 | jq -r '.loaded // false')" = true ]; then loaded=true; break; fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    ctl command "execute in minecraft:the_end run fill 186 100 -14 212 100 14 minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run fill 186 101 -14 212 112 14 minecraft:air" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $((X0 - 2)).5 101 0.5" >/dev/null
    ctl wait 20 >/dev/null
    [ "$(block_name "$X0" 100 0)" = "minecraft:stone" ] || fail "the arena floor is not stone"
}

# `/industrialforegoingsouls info X Y Z`: the line, then its parsed fields.
info() { # info X Y Z
    say "industrialforegoingsouls info $1 $2 $3"
    ctl wait 10 >/dev/null
    INFO_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 -E '^Soul (Laser Base|Pipe|Surge) at' || true)
    [ -n "$INFO_LINE" ] || fail "no /industrialforegoingsouls info reply"
    eval "$(python3 "$PORT/tools/parse_info.py" "$INFO_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the info line did not parse: $INFO_LINE"
    echo "  $INFO_LINE" >&2
}

expect() { # expect NAME ACTUAL WANT
    [ "$2" = "$3" ] || fail "$1 is $2, expected $3"
}

# Summon a warden that cannot move: `NoAI:1b` freezes it completely at this pin (no AI, no gravity).
summon_warden() { # summon_warden X Y Z
    ctl command "execute in minecraft:the_end run summon minecraft:warden $1.5 $2 $3.5 {NoAI:1b,Health:500f}" >/dev/null
    ctl wait 10 >/dev/null
}

# Stand two blocks west of the machine and aim at its west face: a right-click there is a
# `use_item_on`, which is where the lens seat runs. The menu is closed first: a refused click falls
# through to it (`use_without_item`), and a click made while a menu is open belongs to the menu.
aim_machine() {
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $((X0 - 2)).5 101 0.5" >/dev/null
    ctl wait 6 >/dev/null
    ctl look-at-block "$X0" 101 0 west >/dev/null 2>&1 || fail "cannot aim at the machine at $X0"
    ctl wait 6 >/dev/null
}

# A right-click with the held item, with the ctl reply and the open screen in the failure: a click
# that lands in a menu (or off the block) says so instead of "failed".
click_held() { # click_held WHAT
    if ! OUT=$(ctl use-item 2>&1); then
        local screen at
        screen=$(ctl state | jq -r '.screen // ""')
        at=$(ctl looking-at 2>/dev/null | jq -c '{kind, block, pos}' 2>/dev/null || true)
        fail "the right-click with $1 failed: $OUT (screen=$screen, looking at $at)"
    fi
}

# --- the machine's menu (phase S) ------------------------------------------------------------
# Open a block's menu: a plain right-click with an empty hand, which this port answers itself
# (`PlayerRef::open_menu`). The engine's own click path does not open a mod container's content menu
# at this pin (measured by `bibliocraft`; `rftoolsstorage` opens its own the same way).
open_menu_at() { # open_menu_at X Y Z FACE
    ctl close >/dev/null 2>&1 || true
    ctl wait 3
    ctl command "execute in minecraft:the_end run tp @s $(($1 - 2)).5 $2 $3.5" >/dev/null
    ctl wait 4
    ctl look-at-block "$1" "$2" "$3" "$4" >/dev/null 2>&1 || fail "cannot aim at $1,$2,$3"
    ctl wait 3
    ctl interact "$1" "$2" "$3" "$4" >/dev/null || fail "the click on $1,$2,$3 failed"
    ctl wait-for screen container --timeout 10 >/dev/null 2>&1 \
        || fail "no container menu opened at $1,$2,$3 (screen=$(ctl state | jq -r '.screen // ""'), hand $(ctl inventory | jq -c '.held'))"
    ctl wait 3
}
close_menu() { ctl close >/dev/null 2>&1 || true; ctl wait 3; }
# The open menu's own container slots (300+) and what one holds.
container_slots() { ctl screen | jq '[.slots[] | select(.slot >= 300)] | length'; }
container_item() {
    ctl screen | jq -r --arg s "$1" '[.slots[] | select(.slot == ($s | tonumber))][0].item // "empty"'
}
container_count() {
    ctl screen | jq -r --arg s "$1" '[.slots[] | select(.slot == ($s | tonumber))][0].count // 0'
}
carried_item() { ctl screen | jq -r '.carried.item // "empty"'; }
# Take the item out of the hand: a lens or an augment in the hand is *seated* by the click, so the
# menu only opens with an empty hand (as a machine's GUI opens either way; the click carries an item
# into its slot here, which is upstream's `useItemOn`).
hand_off() { ctl select 9 >/dev/null; ctl wait 2; }
# The first inventory slot of the open menu (hotbar or main, below 100) holding `item`.
slot_with() { ctl screen | jq -r --arg i "$1" '[.slots[] | select(.item == $i and .slot < 100)][0].slot // ""'; }
# The whole stack from inventory slot `from` into container slot `to`.
put_stack() { # put_stack FROM TO
    ctl click-slot "$1" >/dev/null || fail "cannot pick up slot $1"
    ctl wait 2
    ctl click-slot "$2" >/dev/null || fail "cannot place into slot $2"
    ctl wait 3
}
# Take the whole stack out of the laser base's container slot `1` (a shift-click moves it to the
# player's inventory). This is the catalyst's exit now: the empty-hand take-back is gone, as
# upstream's GUI is the way its slots are emptied.
take_from_menu() { # take_from_menu SLOT
    open_menu_at "$X0" 101 0 west
    ctl click-slot "$1" shift >/dev/null || fail "the shift-click on slot $1 failed"
    ctl wait 4
    close_menu
}

# --- the parent's laser machinery (phase M2) -------------------------------------------------
# The ore base and the drill are `industrialforegoing`'s blocks: this port only supplies the
# `laser_drill_ore` recipe they run. The helpers are the parent port's own (`tools/e2e.sh`).

# Place an item from the hotbar on the block under X Y Z, looking up at its floor.
place_any() { # place_any X Y Z ITEM
    local x=$1 y=$2 z=$3 item=$4
    ctl command "item replace entity @s hotbar.0 with $item 1" >/dev/null
    ctl wait 6
    ctl select 1 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6
    ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null 2>&1 || fail "cannot aim at the floor under $x,$y,$z"
    ctl wait 8
    ctl place "$x" "$y" "$z" --item "$item" >/dev/null || fail "the $item did not place at $x,$y,$z"
    ctl wait 6
    [ "$(block_name "$x" "$y" "$z")" = "$item" ] \
        || fail "the $item did not place at $x,$y,$z (got '$(block_name "$x" "$y" "$z")')"
}

# The drill one block above the base at X Y Z, placed **from its item while looking down**, which
# is what makes its six-way `facing` `up` and puts the base in its working area below.
place_drill_above() { # place_drill_above X Y Z (of the base)
    local x=$1 y=$2 z=$3 item=industrialforegoing:laser_drill
    ctl command "item replace entity @s hotbar.0 with $item 1" >/dev/null
    ctl wait 6
    ctl select 1 >/dev/null
    # One east and five up: inside vanilla's reach, and the player does not land on the block
    # being placed before the placement lands.
    ctl command "execute in minecraft:the_end run tp @s $((x + 1)).5 $((y + 5)) $z.5" >/dev/null
    ctl wait 4
    ctl look-at-block "$x" "$y" "$z" up >/dev/null 2>&1 || fail "cannot aim at the base's top face"
    ctl wait 2
    ctl place "$x" $((y + 1)) "$z" --item "$item" >/dev/null || fail "the drill did not place above the base"
    ctl wait 4
    [ "$(block_name "$x" $((y + 1)) "$z")" = "$item" ] \
        || fail "the drill did not place at $x $((y + 1)) $z (got '$(block_name "$x" $((y + 1)) "$z")')"
}

# One `/industrialforegoing` command of a laser machine at its position.
lasay() { # lasay X Y Z SUB [ARGS...]
    local x=$1 y=$2 z=$3 sub=$4
    shift 4
    say "industrialforegoing $sub $x $y $z${*:+ $*}"
}

# `/industrialforegoing info` of a laser machine, read from the game's own `[CHAT]` log and then
# from the live message window (the two readers the parent's slice needed).
laser_info() { # laser_info X Y Z base|drill
    local x=$1 y=$2 z=$3 kind=$4 pattern before now line="" attempt
    if [ "$kind" = base ]; then
        pattern='Ore Laser Base at .*, biome '
    else
        pattern='Laser Drill at .*, target '
    fi
    before=$(ctl logs --lines 400 | grep -c "\[CHAT\] $pattern" || true)
    say "industrialforegoing info $x $y $z"
    for attempt in $(seq 1 12); do
        ctl wait 2 >/dev/null
        now=$(ctl logs --lines 400 | grep -c "\[CHAT\] $pattern" || true)
        if [ "$now" -gt "$before" ]; then
            line=$(ctl logs --lines 400 | grep "\[CHAT\] $pattern" \
                | tail -1 | sed 's/^.*\[CHAT\] //' || true)
            break
        fi
    done
    if [ -z "$line" ]; then
        for attempt in $(seq 1 10); do
            say "industrialforegoing info $x $y $z"
            ctl wait 3 >/dev/null
            line=$(ctl messages 60 | jq -r '.chat[]' | grep -E "$pattern" | tail -1 || true)
            [ -n "$line" ] && break
        done
    fi
    [ -n "$line" ] || fail "no fresh /industrialforegoing info reply for the laser machine"
    eval "$(python3 "$PORT/tools/parse_laser.py" "$line")"
    [ "${ok:-0}" = 1 ] || fail "the laser machine's info line did not parse: $line"
    echo "  $line" >&2
}

# One slot of the parent base's container: 0-5 are the lens slots, 6-20 the output slots.
base_slot() { # base_slot X Y Z N
    ctl container "$1" "$2" "$3" | jq -r --argjson n "$4" \
        '.slots[$n] | if . == null then "empty" else "\(.item) x\(.count)" end'
}

# --- a machine's contents on its own item (phase P) ------------------------------------------

# Stand two blocks west of X Y Z and aim at its west face, so a `use-item` is a `use_item_on`.
aim_block() { # aim_block X Y Z
    ctl command "execute in minecraft:the_end run tp @s $(($1 - 2)).5 $2 $3.5" >/dev/null
    ctl wait 6 >/dev/null
    ctl look-at-block "$1" "$2" "$3" west >/dev/null 2>&1 || fail "cannot aim at $1,$2,$3"
    ctl wait 6 >/dev/null
}

# A survival break with the pickaxe, then the drop collected. `block_drops` does not fire for a
# creative break (nothing drops), so this is the only path that carries anything.
break_and_collect() { # break_and_collect X Y Z ITEM
    local x=$1 y=$2 z=$3 item=$4
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
    ctl select 1 >/dev/null
    ctl wait 4 >/dev/null
    if ! BROKEN=$(ctl break "$x" "$y" "$z" 2>&1); then
        fail "breaking $item at $x,$y,$z failed: $BROKEN"
    fi
    ctl wait 10 >/dev/null
    [ "$(block_name "$x" "$y" "$z")" = "minecraft:air" ] \
        || fail "the block at $x,$y,$z survived the break"
    # The drop is an item entity: `ctl collect` walks to it where the build has that verb, and
    # standing on the broken block's own position picks it up as the fallback.
    ctl collect 8 >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
    if ! ctl inventory | jq -e "[.hotbar[], .main[] | select(.item == \"$item\")] | length >= 1" >/dev/null 2>&1; then
        ctl command "execute in minecraft:the_end run tp @s $x.5 $y $z.5" >/dev/null
        ctl wait 20 >/dev/null
    fi
    ctl inventory | jq -e "[.hotbar[], .main[] | select(.item == \"$item\")] | length >= 1" >/dev/null \
        || fail "the broken $item was not picked up: $(ctl inventory | jq -c '{hotbar,main}')"
}

# The `/data get entity @s Inventory` reply: an item's own components ride with it, in whichever
# slot collected it (`SelectedItem` reads the hotbar only, and a collected drop can land in the
# main inventory).
carry_line() {
    ctl command "data get entity @s Inventory" >/dev/null
    ctl wait 6 >/dev/null
    ctl messages 8 | jq -r '.chat[]' | grep -m1 'has the following entity data' || true
}

# `ctl place --item` places from the hotbar only, so a stack that landed in the main inventory is
# moved into the last hotbar slot with the game's own `item` command (`from` copies, which is all a
# placement needs). Never `/item replace` with a freshly given machine: that proves nothing.
hold_carried() { # hold_carried ITEM
    local item=$1 slot
    if ctl inventory | jq -e "[.hotbar[] | select(.item == \"$item\")] | length >= 1" >/dev/null 2>&1; then
        return 0
    fi
    slot=$(ctl inventory | jq -r --arg i "$item" '[.main[] | select(.item == $i)][0].slot // empty')
    [ -n "$slot" ] || fail "the carried $item is in no inventory slot: $(ctl inventory | jq -c '{hotbar,main}')"
    ctl command "item replace entity @s hotbar.8 with minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "item replace entity @s hotbar.8 from entity @s container.$slot" >/dev/null
    ctl wait 6 >/dev/null
    ctl inventory | jq -e "[.hotbar[] | select(.item == \"$item\")] | length >= 1" >/dev/null \
        || fail "the carried $item did not reach the hotbar: $(ctl inventory | jq -c '{hotbar,main}')"
}

# Place the carried stack at X Y Z, on the block below it (the player stands two blocks west).
place_kept() { # place_kept X Y Z ITEM
    local x=$1 y=$2 z=$3 item=$4 attempt reply=""
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    hold_carried "$item"
    for attempt in 1 2 3; do
        ctl select "$item" >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null 2>&1 || true
        ctl wait 2 >/dev/null
        if reply=$(ctl place "$x" "$y" "$z" --item "$item" 2>&1); then
            ctl wait 6 >/dev/null
            [ "$(block_name "$x" "$y" "$z")" = "$item" ] \
                || fail "the carried $item did not place at $x,$y,$z (got '$(block_name "$x" "$y" "$z")')"
            return 0
        fi
        echo "  place attempt $attempt refused: $(tr -d '\n' <<<"$reply" | cut -c1-200)" >&2
        ctl command "execute in minecraft:the_end run kill @e[type=!player,x=$x,y=$y,z=$z,distance=..2]" \
            >/dev/null 2>&1 || true
        ctl wait 10 >/dev/null
    done
    fail "ctl place $item at $x,$y,$z was refused three times: $(ctl inventory | jq -c '{hotbar,main}')"
}


# A hosted run (the workflow exports LAUNCHER) builds a one-mod game from this
# branch, and this port cannot load without its parent; tools/e2e-hosted.sh
# builds the pair there and runs the package read-backs. Locally nothing here
# runs: LAUNCHER is unset and tools/e2e-two-mod.sh supplies the game.
if [ -n "${LAUNCHER:-}" ]; then
    # shellcheck source=tools/e2e-hosted.sh
    . "$PORT/tools/e2e-hosted.sh"
    hosted_prepare_two_mod
    hosted_package_checks
fi

echo "== launch (The End arena, one package with content and code) =="
launch
arena
LOAD_ERRORS=$(ctl logs --lines 500 | grep -c -E "\[load-items/ERROR\]|\[horizon-recipes/ERROR\]|\[horizon-advancements/ERROR\]|\[content/ERROR\]" || true)
expect "the recipe/advancement/block load errors in the game's log" "${LOAD_ERRORS:-0}" 0

echo "== A: the three blocks register, place and read back; an unknown id is refused =="
for id in soul_laser_base soul_network_pipe soul_surge; do
    ctl give "industrialforegoingsouls:$id" 1 >/dev/null || fail "the game refused industrialforegoingsouls:$id"
done
ctl wait 8 >/dev/null
for id in soul_laser_base soul_network_pipe soul_surge; do
    [ "$(held "industrialforegoingsouls:$id")" -ge 1 ] \
        || fail "industrialforegoingsouls:$id did not register: $(ctl inventory | jq -c '.counts')"
done
echo "  the three blocks' items read back out of the inventory"
REFUSED=$(ctl give industrialforegoingsouls:not_a_real_item 1 2>&1 || true)
case "$REFUSED" in
    *"unknown item industrialforegoingsouls:not_a_real_item"*) ;;
    *) fail "an unregistered item id was not refused with the game's own message: $REFUSED" ;;
esac
REFUSED=$(ctl setblock 190 101 -6 industrialforegoingsouls:not_a_real_block 2>&1 || true)
case "$REFUSED" in
    *'"ok":true'*) fail "an unregistered block id was accepted: $REFUSED" ;;
esac
[ "$(block_name 190 101 -6)" = "minecraft:air" ] || fail "an unregistered block id changed the world"
echo "  an unregistered item and block id are refused"

ctl command "execute in minecraft:the_end run setblock $BASE_POS industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name $BASE_POS)" = "industrialforegoingsouls:soul_laser_base" ] \
    || fail "the laser base did not place: '$(block_name $BASE_POS)'"
summon_warden "$X0" 102 0
info $BASE_POS
expect "the block the readout is about" "$KIND" "base"
expect "the empty tank" "$SOULS" 0
expect "the seated lens" "$LENS" "none"
case "$WARDEN" in
    none|*[!0-9.]*) fail "the warden is not in the machine's box: warden=$WARDEN" ;;
    *) ;;
esac
[ "$(python3 -c "print(1 if float('$WARDEN') >= 400 else 0)")" = 1 ] \
    || fail "the summoned warden's health reads $WARDEN"
echo "  warden at $WARDEN health inside the box, the machine empty and lensless"

echo "== B: no lens, a warden in range, 60 ticks: no souls =="
ctl wait 60 >/dev/null
info $BASE_POS
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting the soul tank is not empty)"
    [ "$SOULS" != 0 ] || fail "selftest: the soul tank is $SOULS, expected anything but 0"
fi
expect "the tank after 60 ticks without a lens" "$SOULS" 0
expect "the warden's health, untouched" "$WARDEN" "500.0"
echo "  60 ticks, no lens: souls 0, the warden at 500.0 health"

echo "== C: seat the lens: 60 ticks store two souls an operation and hurt the warden 4 =="
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 8 >/dev/null
ctl select industrialforegoing:blue_laser_lens >/dev/null 2>&1 || fail "the lens is not in the hotbar"
aim_machine
click_held "the lens on the machine"
ctl wait 8 >/dev/null
info $BASE_POS
expect "the seated lens" "$LENS" "industrialforegoing:blue_laser_lens"
expect "the lens the seat took from the hand" "$(held industrialforegoing:blue_laser_lens)" 0
ctl wait 60 >/dev/null
info $BASE_POS
[ "$SOULS" -gt 0 ] || fail "60 ticks with the lens and a warden stored no souls"
OPERATIONS=$(python3 -c "print(round((500.0 - float('$WARDEN')) / 4))")
[ "$OPERATIONS" -ge 1 ] || fail "the warden was never hurt (health $WARDEN)"
[ "$SOULS" = "$((OPERATIONS * 2))" ] \
    || fail "the tank holds $SOULS souls for $OPERATIONS operations, expected $((OPERATIONS * 2))"
[ "$(python3 -c "print(1 if float('$WARDEN') < 500.0 else 0)")" = 1 ] \
    || fail "the warden is still at $WARDEN health after the operations"
echo "  the lens: $OPERATIONS operations, $SOULS souls, warden $WARDEN health"

echo "== D: the menu takes the lens out, and the tank does not move =="
# The catalyst leaves through the menu's slot 300: the machine's slots are its container now, so the
# GUI is the way they are emptied, as upstream's Titanium screen is. The tank must then stand still.
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
take_from_menu 300
info $BASE_POS
expect "the lens the menu took out" "$LENS" "none"
TAKEN=$(held industrialforegoing:blue_laser_lens)
[ "$TAKEN" -ge 1 ] || fail "the menu did not hand the lens to the inventory"
BEFORE=$SOULS
ctl wait 60 >/dev/null
info $BASE_POS
expect "the tank after 60 ticks with the lens out" "$SOULS" "$BEFORE"
echo "  the lens taken out through the menu: the tank stays at $SOULS souls for 60 ticks"

echo "== D2: the efficiency augment is seated by a click, and speed is refused =="
# Titanium's augment inventory is two slots; `canAcceptAugment` on this machine refuses Speed and
# accepts Efficiency, and `onWork` rescales the bar to `floor(20 x efficiency)` after an operation.
ctl command "give @s industrialforegoing:efficiency_addon_tier_2 1" >/dev/null
ctl wait 8 >/dev/null
ctl select industrialforegoing:efficiency_addon_tier_2 >/dev/null 2>&1 \
    || fail "the efficiency addon is not in the hotbar"
aim_machine
click_held "the efficiency addon on the machine"
ctl wait 8 >/dev/null
info $BASE_POS
expect "the efficiency the seated augment reads" "$EFFICIENCY" "0.80"
expect "the addon the seat took from the hand" "$(held industrialforegoing:efficiency_addon_tier_2)" 0
# The bar rescales at the end of the next operation, with or without the lens seated (upstream's
# `onWork` runs on the bar, not on the harvest), so one bar later it is 16 and not 20.
ctl wait 20 >/dev/null
info $BASE_POS
expect "the bar the augment rescales" "$PROGRESS_MAX" 16
echo "  efficiency 0.80 seated; the bar is $PROGRESS_MAX after one operation"
# A speed addon is refused: it stays in the hand and no slot takes it.
ctl command "give @s industrialforegoing:speed_addon_tier_1 1" >/dev/null
ctl wait 8 >/dev/null
ctl select industrialforegoing:speed_addon_tier_1 >/dev/null 2>&1 \
    || fail "the speed addon is not in the hotbar"
aim_machine
ctl use-item >/dev/null 2>&1 || true
ctl wait 8 >/dev/null
# The refused click falls through to the menu (`use_without_item`), so close it: the next phase's
# right-click belongs to the world.
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
info $BASE_POS
expect "the efficiency after the refused speed addon" "$EFFICIENCY" "0.80"
expect "the refused speed addon is still held" "$(held industrialforegoing:speed_addon_tier_1)" 1
echo "  a speed addon is refused and stays in the hand"

echo "== D3: the shortened bar (16 ticks) ten times over one 160-tick window =="
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 8 >/dev/null
ctl select industrialforegoing:blue_laser_lens >/dev/null 2>&1 || fail "the lens is not in the hotbar"
aim_machine
click_held "the lens on the machine"
ctl wait 8 >/dev/null
info $BASE_POS
expect "the lens back in with the augment seated" "$LENS" "industrialforegoing:blue_laser_lens"
ctl wait 24 >/dev/null
info $BASE_POS
expect "the bar still the augmented one" "$PROGRESS_MAX" 16
SOULS_BEFORE=$SOULS
ctl wait 160 >/dev/null
info $BASE_POS
GAINED=$((SOULS - SOULS_BEFORE))
# The two readouts cost a couple of ticks each, so the window is ~170 ticks: ten or eleven 16-tick
# operations. The plain 20-tick bar fits eight in the same window (16 souls), so the bound is what
# separates the two rates; the unit test pins the exact 10-in-160.
if [ "$SELFTEST" = augment ]; then
    echo "(selftest: asserting the plain bar's rate)"
    [ "$GAINED" -le 16 ] \
        || fail "selftest: the shortened bar gained $GAINED souls, expected no more than the plain bar's 16"
fi
[ "$GAINED" -ge 20 ] \
    || fail "the shortened bar stored $GAINED souls in the window, less than ten 16-tick operations (the plain bar fits eight)"
echo "  efficiency 0.80: bar $PROGRESS_MAX, $GAINED souls in the window (the plain bar fits 8 operations)"

echo "== E: the pipe pulls 4 a tick into a network of 4 souls a pipe =="
# The tank must not move on its own while the pipe is measured: the lens comes back out through the
# menu (D3 left it in, and a seated lens keeps harvesting a warden every 16 ticks).
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
take_from_menu 300
info $BASE_POS
expect "the lens out again for the pipe measurement" "$LENS" "none"
say "industrialforegoingsouls souls $BASE_POS 50"
ctl wait 6 >/dev/null
info $BASE_POS
expect "the seeded tank" "$SOULS" 50
ctl command "execute in minecraft:the_end run setblock $((X0 + 1)) 101 0 industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 12 >/dev/null
info $BASE_POS
PIPE_SOULS=$SOULS
# One pipe is a network of four souls, so it takes exactly four out of the machine and stops: the
# pull is one transfer a tick, and the network has nowhere else to put them.
expect "the machine after the first pipe pulled" "$PIPE_SOULS" 46
info $((X0 + 1)) 101 0
expect "the readout's block" "$KIND" "pipe"
expect "the one-pipe network" "$NETWORK" 4
expect "the one-pipe capacity" "$NET_CAP" 4
ctl command "execute in minecraft:the_end run setblock $((X0 + 2)) 101 0 industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 20 >/dev/null
info $((X0 + 1)) 101 0
expect "the two-pipe capacity" "$NET_CAP" 8
expect "the two-pipe network" "$NETWORK" 8
info $BASE_POS
expect "the machine after the second pipe pulled" "$SOULS" 42
echo "  the machine at $PIPE_SOULS souls after one pipe, 42 after two; the network 4/4 then 8/8"

echo "== J: the pipe joins a pipe and a soul handler, and not a plain block (0.2.6) =="
# Upstream's `SoulPipeBlock.connectsTo` gives a side the `pipe` state next to a `SoulPipeBlock` or a
# `SoulSurgeBlock`, and the `block` state next to a network connection or a soul handler
# (FINDINGS.md). 26.3 builds a pipe's shape itself, from a `chorus_plant` template plus
# `connects_to` -> `#industrialforegoingsouls:soul_connects`, so the two joined states collapse to
# one boolean a side (notes.md §3 item 5) — but **both** must still join, and the laser base is this
# mod's only soul handler.
JX=196
JZ=-6
# The differential on the same pipe: plain stone on the north side joins nothing; a pipe on the east
# side joins. The arena floor is stone as well, so a `down` join would show if the tag were too wide.
ctl command "execute in minecraft:the_end run setblock $JX 101 $JZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((JX + 1)) 101 $JZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl command "execute in minecraft:the_end run setblock $JX 101 $((JZ - 1)) minecraft:stone" >/dev/null
ctl wait 12 >/dev/null
expect "the probe pipe's block" "$(block_name $JX 101 $JZ)" "industrialforegoingsouls:soul_network_pipe"
expect "the pipe's north side next to stone" "$(block_prop $JX 101 $JZ north)" false
expect "the pipe's east side next to a pipe" "$(block_prop $JX 101 $JZ east)" true
for prop in south west up down; do
    expect "the pipe's $prop side (open air, or stone the tag does not name)" \
        "$(block_prop $JX 101 $JZ "$prop")" false
done
echo "  beside a pipe: east=true; beside stone: north=false, and south/west/up/down=false"
echo "  the probe pipe's state, read back: $(ctl block $JX 101 $JZ | jq -r '.state')"
# The same pipe, its north neighbour replaced by the laser base: the neighbour change has to give
# that side the join upstream's `connectsTo` gives a soul handler.
ctl command "execute in minecraft:the_end run setblock $JX 101 $((JZ - 1)) industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 12 >/dev/null
expect "the laser base north of the probe pipe" "$(block_name $JX 101 $((JZ - 1)))" \
    "industrialforegoingsouls:soul_laser_base"
expect "the pipe's north side next to the soul handler" "$(block_prop $JX 101 $JZ north)" true
if [ "$SELFTEST" = joins ]; then
    echo "(selftest: asserting the pipe does not join the laser base)"
    expect "selftest: the pipe's north side next to the soul handler" \
        "$(block_prop $JX 101 $JZ north)" false
fi
expect "the pipe's east side still a pipe" "$(block_prop $JX 101 $JZ east)" true
for prop in south west up down; do
    expect "the pipe's $prop side after the base joined" "$(block_prop $JX 101 $JZ "$prop")" false
done
# The join belongs to the pipe, not to the handler: upstream's `block` state is drawn on the pipe,
# and the laser base's own state has no pipe property declared at all.
BASE_STATE=$(ctl block $JX 101 $((JZ - 1)) | jq -r '.state // ""')
case "$BASE_STATE" in
    *north=*|*east=*|*south=*|*west=*|*up=*|*down=*)
        fail "the laser base's own state carries a pipe property: $BASE_STATE" ;;
    *) ;;
esac
echo "  the pipe beside the base: north=true, east=true; the base's own state: '${BASE_STATE:-none}'"
echo "  the joined pipe's state, read back: $(ctl block $JX 101 $JZ | jq -r '.state')"
# The other path a join comes from: a pipe *placed* beside a base already in the world (the case
# above ran through the neighbour's shape update, this one through `pipe_with_connections`).
PX=200
PZ=-6
ctl command "execute in minecraft:the_end run setblock $PX 101 $((PZ - 1)) industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 8 >/dev/null
ctl command "execute in minecraft:the_end run setblock $PX 101 $PZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 12 >/dev/null
expect "the pipe placed beside an existing laser base" "$(block_prop $PX 101 $PZ north)" true
# And upstream's second joined block: a `SoulSurgeBlock` takes the `pipe` state, the same join.
SX=204
SZ=-6
ctl command "execute in minecraft:the_end run setblock $SX 101 $((SZ - 1)) industrialforegoingsouls:soul_surge" >/dev/null
ctl wait 8 >/dev/null
ctl command "execute in minecraft:the_end run setblock $SX 101 $SZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 12 >/dev/null
expect "the pipe placed beside a surge" "$(block_prop $SX 101 $SZ north)" true
echo "  a pipe placed beside a base or a surge joins that side too"
# The probe pieces are not part of any other phase: clear them, so a later count cannot see them.
ctl command "execute in minecraft:the_end run fill 194 101 -8 206 101 -5 minecraft:air" >/dev/null
ctl wait 6 >/dev/null

echo "== F: a placed surge takes its facing from the clicked face =="
# A full block under the click, so the ray hits a shape the harness can name: the surge goes on its
# top face and takes `facing=up`, which is `state_for_placement`'s whole rule.
ctl command "execute in minecraft:the_end run setblock 198 101 2 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 196.5 101 2.5" >/dev/null
ctl wait 6 >/dev/null
ctl command "item replace entity @s hotbar.1 with industrialforegoingsouls:soul_surge 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 2 >/dev/null
if ! AIM=$(ctl look-at-block 198 101 2 up 2>&1); then fail "cannot aim at the stone top: $AIM"; fi
ctl wait 8 >/dev/null
if ! PLACED=$(ctl place 198 102 2 --item industrialforegoingsouls:soul_surge 2>&1); then
    fail "the surge did not place on the stone: $PLACED"
fi
ctl wait 8 >/dev/null
expect "the placed surge's block" "$(block_name 198 102 2)" "industrialforegoingsouls:soul_surge"
expect "the facing a top-face placement takes" "$(block_prop 198 102 2 facing)" "up"
info 198 102 2
expect "the placed surge's facing" "$FACING" "up"
expect "the placed surge's network (no pipe)" "$NETWORK" 0
echo "  a top-face placement gives facing=up, and the readout agrees"
ctl command "execute in minecraft:the_end run setblock 198 102 2 minecraft:air" >/dev/null
ctl wait 6 >/dev/null

echo "== G: the surge spends a soul on 300 ticks and random-ticks the block it is mounted on =="
# Nothing grows on its own: every random tick the wheat gets below came from the surge.
REPLY=$(ctl command "gamerule random_tick_speed 0" 2>&1 || true)
case "$REPLY" in
    *random_tick_speed*|*"has been set"*) ;;
    *) fail "gamerule random_tick_speed 0 was refused: $REPLY" ;;
esac
ctl command "execute in minecraft:the_end run fill $((AX - 1)) 101 -2 $((AX + 1)) 101 1 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $((BX - 1)) 101 -2 $((BX + 1)) 101 1 minecraft:stone" >/dev/null
for x in "$AX" "$BX"; do
    ctl command "execute in minecraft:the_end run setblock $x 101 0 minecraft:farmland[moisture=7]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $x 102 0 minecraft:wheat[age=0]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((x - 1)) 102 0 minecraft:glowstone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((x + 1)) 102 0 minecraft:glowstone" >/dev/null
done
# A crop's own shape is two pixels tall at age 0, so the harness cannot click its side; the surge
# goes in with its state (the placement rule itself is proven in phase F).
ctl command "execute in minecraft:the_end run setblock $AX 102 -1 industrialforegoingsouls:soul_surge[facing=north]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AX 102 -2 industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 10 >/dev/null
expect "the accelerated wheat's age" "$(block_prop "$AX" 102 0 age)" 0
expect "the control wheat's age" "$(block_prop "$BX" 102 0 age)" 0
expect "the surge's facing" "$(block_prop "$AX" 102 -1 facing)" "north"
say "industrialforegoingsouls souls $AX 102 -2 8"
ctl wait 6 >/dev/null
info "$AX" 102 -1
expect "the readout's block" "$KIND" "surge"
expect "the surge's facing in the readout" "$FACING" "north"
expect "the surge powered" "$POWERED" "false"
expect "the surge's network" "$NETWORK" 3
expect "the surge's network capacity (one pipe)" "$NET_CAP" 4
[ "$WAIT" -lt 300 ] || fail "the surge bought no accelerated ticks from the network: wait $WAIT"
say "industrialforegoingsouls wait $AX 102 -1 300"
# 1,200 game ticks, not 400: the surge's tick lands roughly one game tick in four (measured: 95
# decrements per 414 ticks), so a 400-tick window gives ~95 surge ticks and a 3% roll leaves a
# **6.4%** chance that nothing is accelerated at all — the 0.2.3 run hit exactly that window and the
# wheat stayed at age 0. 1,200 ticks is ~275 surge ticks, where the chance of no roll is ~0.02%.
ctl wait 1200 >/dev/null
info "$AX" 102 -1
[ "$WAIT" -lt 300 ] || fail "the surge's 300 ticks did not fall under acceleration: $WAIT"
AGE_A=$(block_prop "$AX" 102 0 age)
AGE_B=$(block_prop "$BX" 102 0 age)
echo "  after 1200 ticks: accelerated wheat age $AGE_A, control age $AGE_B, surge wait $WAIT/300"
[ "$AGE_A" -gt 0 ] || fail "the surged wheat never grew (age $AGE_A)"
if [ "$SELFTEST" = grow ]; then
    echo "(selftest: asserting the control wheat grew)"
    [ "$AGE_B" -gt 0 ] || fail "selftest: the control wheat's age is $AGE_B, expected it above 0"
fi
expect "the control wheat's age (random_tick_speed 0)" "$AGE_B" 0

echo "== H: the surge stops while it is powered =="
ctl command "execute in minecraft:the_end run setblock $((AX + 1)) 102 -1 minecraft:redstone_block" >/dev/null
ctl wait 10 >/dev/null
info "$AX" 102 -1
expect "the surge powered by the redstone block" "$POWERED" "true"
WAIT_BEFORE=$WAIT
ctl wait 30 >/dev/null
info "$AX" 102 -1
expect "the surge's ticks while powered" "$WAIT" "$WAIT_BEFORE"
ctl command "execute in minecraft:the_end run setblock $((AX + 1)) 102 -1 minecraft:air" >/dev/null
ctl wait 10 >/dev/null
info "$AX" 102 -1
expect "the surge powered again after the redstone is gone" "$POWERED" "false"
echo "  powered: wait frozen at $WAIT; unpowered again"

echo "== U: the surge's enabled and connection states, written without losing its block entity (0.2.9) =="
# `SoulSurgeBlock` keeps `enabled`, `top`, `up`, `down`, `east`, `west` as block states that its
# `neighborChanged` rewrites. The pin can rewrite a property and keep the block entity
# (`ServerHost::set_block_property`: "The block entity stays"), so the tick writes them and this
# phase reads them back. The counter is the witness that the entity survived: `wait 120` is
# written into the entity, a state write follows, and the read must still be 120.
UX=210
UZ=-10
UY=101
ctl command "execute in minecraft:the_end run fill $((UX - 2)) 101 $((UZ - 2)) $((UX + 2)) 103 $((UZ + 2)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((UX - 2)).5 101 $UZ.5" >/dev/null
ctl command "execute in minecraft:the_end run setblock $UX $UY $UZ industrialforegoingsouls:soul_surge[facing=north]" >/dev/null
ctl wait 10 >/dev/null
expect "the surge's block" "$(block_name $UX $UY $UZ)" "industrialforegoingsouls:soul_surge"
expect "a fresh surge is enabled" "$(block_prop $UX $UY $UZ enabled)" "true"
expect "a fresh surge's top connection" "$(block_prop $UX $UY $UZ top)" "false"
expect "a fresh surge's east connection" "$(block_prop $UX $UY $UZ east)" "false"
echo "  a fresh surge: $(ctl block $UX $UY $UZ | jq -r '.state')"

# The front: a pipe in front of the surge makes `top` true, and stone in the same place false.
ctl command "execute in minecraft:the_end run setblock $UX $UY $((UZ - 1)) industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 8 >/dev/null
expect "the pipe in front: top" "$(block_prop $UX $UY $UZ top)" "true"
ctl command "execute in minecraft:the_end run setblock $UX $UY $((UZ - 1)) minecraft:stone" >/dev/null
ctl wait 8 >/dev/null
expect "stone in front: top (the differential)" "$(block_prop $UX $UY $UZ top)" "false"

# The side: facing north, the model's east side is the east neighbour (the jar's clockwise side).
ctl command "execute in minecraft:the_end run setblock $((UX + 1)) $UY $UZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 8 >/dev/null
expect "the pipe east: east" "$(block_prop $UX $UY $UZ east)" "true"
# The upside: a pipe above makes `up` true.
ctl command "execute in minecraft:the_end run setblock $UX $((UY + 1)) $UZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 8 >/dev/null
expect "the pipe above: up" "$(block_prop $UX $UY $UZ up)" "true"
echo "  the connections read back: $(ctl block $UX $UY $UZ | jq -r '.state')"

# The frame of the connected surge, for the visual leg.
ctl look-at-block $UX $UY $UZ west >/dev/null 2>&1 || true
ctl wait 6 >/dev/null
SHOT_DIR=${SHOT_DIR:-$SCRATCH/shots}
mkdir -p "$SHOT_DIR"
ctl screenshot "$SHOT_DIR/surge-connections.png" >/dev/null || fail "the surge screenshot failed"
[ -s "$SHOT_DIR/surge-connections.png" ] || fail "the surge screenshot is empty"

# The redstone: the east pipe becomes a redstone block - `enabled` false, `east` false again.
ctl command "execute in minecraft:the_end run setblock $((UX + 1)) $UY $UZ minecraft:redstone_block" >/dev/null
ctl wait 10 >/dev/null
expect "the powered surge is disabled" "$(block_prop $UX $UY $UZ enabled)" "false"
expect "the redstone block is no pipe" "$(block_prop $UX $UY $UZ east)" "false"
echo "  powered: $(ctl block $UX $UY $UZ | jq -r '.state')"

# The witness that the state writes kept the block entity: its bought ticks.
say "industrialforegoingsouls wait $UX $UY $UZ 120"
ctl wait 8 >/dev/null
info $UX $UY $UZ
expect "the wait the command wrote" "$WAIT" 120
# One more state write: a pipe on the front side flips `top`.
ctl command "execute in minecraft:the_end run setblock $UX $UY $((UZ - 1)) industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 8 >/dev/null
expect "the front pipe after the wait was written: top" "$(block_prop $UX $UY $UZ top)" "true"
info $UX $UY $UZ
if [ "$SELFTEST" = surge ]; then
    echo "(selftest: asserting the state writes dropped the block entity's counter)"
    [ "$WAIT" = 0 ] || fail "selftest: the surge's wait is $WAIT, expected 0 after the state writes"
fi
expect "the wait after the state write (the block entity stayed)" "$WAIT" 120
echo "  the wait survived the state write: $WAIT/300"

# Unpower it: `enabled` true again, and the counter it kept starts falling (a target behind it).
ctl command "execute in minecraft:the_end run setblock $UX $UY $((UZ + 1)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((UX + 1)) $UY $UZ minecraft:air" >/dev/null
ctl wait 10 >/dev/null
expect "the unpowered surge is enabled" "$(block_prop $UX $UY $UZ enabled)" "true"
info $UX $UY $UZ
{ [ "$WAIT" -gt 0 ] && [ "$WAIT" -lt 120 ]; } || fail "the kept counter did not start falling: wait $WAIT"
echo "  unpowered again: enabled true, the kept wait fell to $WAIT/300"

# V. The pipe's client particles. Upstream `SoulPipeBlock.animateTick` rolls
#    `IFSoulsClient.SOUL_PIPES_PARTICLES` once per direction and, when both sides of that axis
#    are joined, spawns one `SCULK_SOUL` drifting along it. The pin has the hook
#    (`block_animate_tick`) and the submit (`ClientHost::add_particle`), so the differential is
#    the chance itself: the same pipe, the config file rewritten on disk (the engine polls it),
#    1.0 against 0.0, counted by the animate tick's own accepted submissions (`spawned` in the
#    pipe's info line; the hosted `ctl state` particle map did not record a mod-spawned vanilla
#    particle). The frames are still taken for the visual leg and their bright palette counted.
echo "== V: the pipe's sculk particles, spawned by the client (0.2.10) =="
PX=204; PY=101; PZ=8
SHOT_DIR=${SHOT_DIR:-$SCRATCH/shots}
mkdir -p "$SHOT_DIR"
ctl command "execute in minecraft:the_end run fill $((PX - 2)) 101 $((PZ - 2)) $((PX + 2)) 103 $((PZ + 2)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $PX.5 101 $((PZ + 3)).5" >/dev/null
ctl wait 10 >/dev/null
for dx in -1 0 1; do
    ctl command "execute in minecraft:the_end run setblock $((PX + dx)) $PY $PZ industrialforegoingsouls:soul_network_pipe" >/dev/null
done
ctl wait 10 >/dev/null
expect "the middle pipe's east join" "$(block_prop $PX $PY $PZ east)" true
expect "the middle pipe's west join" "$(block_prop $PX $PY $PZ west)" true
# The pipe holds souls in this leg as the slice describes, though upstream's particle gate is the
# joined sides, not the network: three pipes hold twelve, four are seeded.
say "industrialforegoingsouls souls $PX $PY $PZ 4"
ctl wait 10 >/dev/null
info $PX $PY $PZ
expect "the pipe's network" "$NETWORK" 4
expect "the pipe's network capacity" "$NET_CAP" 12
ctl look-at-block $PX $PY $PZ south >/dev/null 2>&1 || fail "cannot aim at the pipe at $PX,$PY,$PZ"
ctl wait 6 >/dev/null
echo "  the client at phase V: $(ctl state | jq -c '{dimension, player: .player.position, particles: .particles}')"
# The Particles video option thins what the engine creates before `made` records it: at minimal
# only always-visible types pass (`ParticleType::override_limiter`), and sculk_soul is not one.
# The hosted instance's options.txt is not the player default, so ask for all here (the option is
# an index: 0 all, 1 decreased, 2 minimal), as a player who wants to see the particles would.
ctl options-set particles 0 >/dev/null || fail "cannot set the particles option to all"
echo "  the particles option: $(ctl options-get particles | jq -c '.')"
CONFIG_FILE=$SCRATCH/config/industrialforegoingsouls/config.json
[ -f "$CONFIG_FILE" ] || fail "the config file the game writes is missing"
set_particles() { # set_particles VALUE
    python3 - "$CONFIG_FILE" "$1" <<'PY'
import json, sys
path, value = sys.argv[1], float(sys.argv[2])
with open(path) as handle:
    config = json.load(handle)
config["pipes_particles"] = value
with open(path, "w") as handle:
    json.dump(config, handle)
PY
    # The engine polls the file about once a second, and the animate picks then need time to
    # land on the pipe: ten seconds is 200 ticks (667 picks of a 16-cube a tick hit one block
    # about 0.16 a tick).
    ctl wait 200 >/dev/null
}
# `ctl state`'s particle map (`ParticleEngine.made()`) is echoed for the record only: three
# hosted runs measured it not recording a mod-spawned vanilla particle (it stayed empty while
# add_particle answered true), so it is not the assertion.
made_sculk() { ctl state | jq -r '.particles.sculk_soul // 0'; }
particle_shot() { # particle_shot NAME; sets SHOT_COUNT
    ctl screenshot "$SHOT_DIR/$1.png" >/dev/null || fail "the screenshot $1 failed (offscreen renderer)"
    SHOT_COUNT=$(python3 "$PORT/tools/parse_gui.py" "$SHOT_DIR/$1.png" --particles) \
        || fail "the screenshot $1 cannot be counted"
}
MADE_A=$(made_sculk)
info $PX $PY $PZ
SPAWN_A=$SPAWNED
set_particles 1.0
# The relay's proof: the pipe reads the chance the file now names, so a still counter below is the
# spawn path, not a reload that never happened.
info $PX $PY $PZ
[ "$PARTICLES" = "1.00" ] \
    || fail "the config reload did not reach the mod: pipes_particles reads $PARTICLES, expected 1.00"
MADE_B=$(made_sculk)
SPAWN_B=$SPAWNED
echo "  the client's particle map at 1.0: $(ctl state | jq -c '.particles')"
particle_shot particles-on
SHOT_ON=$SHOT_COUNT
set_particles 0.0
MADE_C=$(made_sculk)
info $PX $PY $PZ
SPAWN_C=$SPAWNED
echo "  the client's particle map at 0.0: $(ctl state | jq -c '.particles')"
particle_shot particles-off
SHOT_OFF=$SHOT_COUNT
# The chance the pipe reads is the server's config, and the client reloads the same file on its
# own poll: the first ticks after the write can still run the old chance. So the 0.0 assertion is
# a settled second window, not the moment the file changed:
ctl wait 100 >/dev/null
info $PX $PY $PZ
SPAWN_D=$SPAWNED
# The assertion is the animate tick's own accepted submissions (the `spawned` field of the pipe's
# `/industrialforegoingsouls info`), not `ctl state`'s particle map: the hosted runs measured that
# map not recording a mod-spawned vanilla particle (it stayed empty while add_particle answered
# true), so the engine's debug map cannot carry the verdict.
if [ "$SELFTEST" = particles ]; then
    echo "(selftest: asserting the joined pipe spawned no particles)"
    [ "$SPAWN_B" = "$SPAWN_A" ] \
        || fail "selftest: the pipe spawned $((SPAWN_B - SPAWN_A)) particles at chance 1.0, expected 0"
else
    [ "$SPAWN_B" -gt "$SPAWN_A" ] \
        || fail "the joined pipe spawned no particles at chance 1.0 ($SPAWN_A -> $SPAWN_B)"
    [ "$SPAWN_D" = "$SPAWN_C" ] \
        || fail "the pipe kept spawning particles at the settled chance 0.0 ($SPAWN_C -> $SPAWN_D)"
fi
echo "  pipe particles spawned: $SPAWN_A -> $SPAWN_B at chance 1.0, then $SPAWN_C -> $SPAWN_D settled at 0.0 (the map: $MADE_A -> $MADE_B -> $MADE_C)"
# The two frames are kept for the visual leg (the workflow exports them): the bright sculk-soul
# palette is counted as corroboration, and the agent read-opens each PNG and records its verdict
# (a pixel count alone is not a visual check).
echo "  bright sculk-soul palette in the frames: $SHOT_ON at 1.0, $SHOT_OFF at 0.0"
set_particles 0.1

echo "== R: waterlogging on the pipe and the surge =="
# Both upstream blocks are `SimpleWaterloggedBlock`s: a water bucket fills the state, an empty one
# takes the water back, and the machine works either way. This port's interface cannot carry the
# engine's bucket path (a content block's interfaces are its template's), so the click is the block's
# own, exactly as the lens and the augment seat (`src/lib.rs` `waterlog_click`). The engine still
# reads the water from the state: `state_fluid_state` answers water for a `waterlogged=true` state.
#
# The differential is the network: a **waterlogged** pipe still pulls the laser base's souls, and the
# hand trades its bucket, which a state-only port (no interaction) could not do.
WX=208
BX=207
WZ=3
# The surge corner: a stone target to the surge's south, one pipe for its network.
TX=204
TZ=-6
ctl command "difficulty peaceful" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl wait 8 >/dev/null
# The base goes in empty and the pipe beside it, so the pipe can be read dry and filled **before** the
# tank is seeded: one with souls would be pulled from in the same tick the pipe is placed.
ctl command "execute in minecraft:the_end run setblock $BX 101 $WZ industrialforegoingsouls:soul_laser_base" >/dev/null
ctl command "execute in minecraft:the_end run setblock $WX 101 $WZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 8 >/dev/null
expect "the waterlogging pipe's block" "$(block_name $WX 101 $WZ)" "industrialforegoingsouls:soul_network_pipe"
expect "the machine the pipe will pull from" "$(block_name $BX 101 $WZ)" "industrialforegoingsouls:soul_laser_base"
# The counterfactual first: a fresh pipe is dry.
expect "a fresh pipe's waterlogged state" "$(block_prop $WX 101 $WZ waterlogged)" "false"
info $WX 101 $WZ
expect "the dry pipe's readout" "$WATERLOGGED" "false"
expect "the one-pipe network" "$NETWORK" 0
expect "the one-pipe capacity" "$NET_CAP" 4
echo "  a fresh pipe is dry (waterlogged false), network 0/4"

# A full bucket fills it: `SimpleWaterloggedBlock.canPlaceLiquid` on a dry block.
ctl command "give @s minecraft:water_bucket 1" >/dev/null
ctl wait 6 >/dev/null
ctl select minecraft:water_bucket >/dev/null 2>&1 || fail "the water bucket is not in the hotbar"
ctl command "execute in minecraft:the_end run tp @s $WX.5 101 $((WZ - 2)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $WX 101 $WZ north >/dev/null 2>&1 || fail "cannot aim at the pipe at $WX,101,$WZ"
ctl wait 6 >/dev/null
click_held "the water bucket on the pipe"
ctl wait 6 >/dev/null
expect "the waterlogged pipe's state" "$(block_prop $WX 101 $WZ waterlogged)" "true"
info $WX 101 $WZ
expect "the waterlogged pipe's readout" "$WATERLOGGED" "true"
if [ "$SELFTEST" = waterlog ]; then
    echo "(selftest: asserting the bucket left the pipe dry)"
    expect "selftest: the pipe's waterlogged state" "$WATERLOGGED" "false"
fi
echo "  hand after the pour: $(ctl inventory | jq -c '.counts')" >&2
expect "the empty bucket the pour left in the hand" "$(held minecraft:bucket)" 1
expect "the water bucket the pour used up" "$(held minecraft:water_bucket)" 0
echo "  a water bucket: waterlogged true, the hand now holds the empty bucket"

# The network still moves souls through the waterlogged pipe: 50 seeded, 4 in the pipe, 46 left. The
# seed's own reply ("souls 50/1350.") is in the log above the readback.
say "industrialforegoingsouls souls $BX 101 $WZ 50"
ctl wait 16 >/dev/null
info $BX 101 $WZ
expect "the machine after a waterlogged pipe pulled" "$SOULS" 46
info $WX 101 $WZ
expect "the waterlogged pipe's network" "$NETWORK" 4
expect "the pipe is still waterlogged after the transfer" "$WATERLOGGED" "true"
echo "  the waterlogged pipe pulled the seeded 50 down to $SOULS into a 4/4 network"

# An empty bucket takes the water back out: `BucketPickup.pickupBlock`.
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
ctl command "give @s minecraft:bucket 1" >/dev/null
ctl wait 6 >/dev/null
ctl select minecraft:bucket >/dev/null 2>&1 || fail "the empty bucket is not in the hotbar"
ctl command "execute in minecraft:the_end run tp @s $WX.5 101 $((WZ - 2)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $WX 101 $WZ north >/dev/null 2>&1 || fail "cannot aim at the pipe for the drain"
ctl wait 6 >/dev/null
click_held "the empty bucket on the pipe"
ctl wait 6 >/dev/null
expect "the drained pipe's state" "$(block_prop $WX 101 $WZ waterlogged)" "false"
info $WX 101 $WZ
expect "the drained pipe's readout" "$WATERLOGGED" "false"
echo "  hand after the drain: $(ctl inventory | jq -c '.counts')" >&2
expect "the water bucket the drain gave back" "$(held minecraft:water_bucket)" 1
expect "the empty bucket the drain used up" "$(held minecraft:bucket)" 0
echo "  an empty bucket: waterlogged false, the water bucket back in the inventory"

# The surge: a state written with the property reads back, and it still spends a soul.
ctl command "execute in minecraft:the_end run setblock $TX 101 $((TZ + 1)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $TX 101 $TZ industrialforegoingsouls:soul_surge[facing=north,waterlogged=true]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((TX + 1)) 101 $TZ industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 10 >/dev/null
expect "the surge's waterlogged state read back" "$(block_prop $TX 101 $TZ waterlogged)" "true"
expect "the surge's facing read back" "$(block_prop $TX 101 $TZ facing)" "north"
# A surge spends its first soul on the tick it sees one, so the network reads 3 of the 4 seeded and
# the wait is already falling: that is the soul a waterlogged surge spent (phase G's own shape).
say "industrialforegoingsouls souls $((TX + 1)) 101 $TZ 4"
ctl wait 6 >/dev/null
info $TX 101 $TZ
expect "the waterlogged surge's readout" "$WATERLOGGED" "true"
expect "the soul a waterlogged surge spent of the 4 seeded" "$NETWORK" 3
[ "$WAIT" -lt 300 ] || fail "the waterlogged surge bought no accelerated ticks: wait $WAIT"
WAIT_BEFORE=$WAIT
ctl wait 20 >/dev/null
info $TX 101 $TZ
[ "$WAIT" -lt "$WAIT_BEFORE" ] \
    || fail "the waterlogged surge's ticks stopped at $WAIT (was $WAIT_BEFORE)"
echo "  a waterlogged surge reads its state back, spends a soul and runs ($WAIT_BEFORE -> $WAIT/300)"

# The counterfactual for the surge state: the property is the state's, not the model's.
ctl command "execute in minecraft:the_end run setblock $((TX - 2)) 101 $TZ industrialforegoingsouls:soul_surge[facing=north,waterlogged=false]" >/dev/null
ctl wait 8 >/dev/null
expect "a dry surge's waterlogged state" "$(block_prop $((TX - 2)) 101 $TZ waterlogged)" "false"
info $((TX - 2)) 101 $TZ
expect "the dry surge's readout" "$WATERLOGGED" "false"

# The laser base is not waterloggable upstream, and this package declares no such state on it: the
# game's own parser refuses the property rather than silently taking a default state.
REFUSED=$(ctl setblock $BX 101 $WZ "industrialforegoingsouls:soul_laser_base[waterlogged=true]" 2>&1 || true)
case "$REFUSED" in
    *'"ok":true'*) fail "the laser base accepted a waterlogged state: $REFUSED" ;;
esac
expect "the laser base after the refused waterlogged state" "$(block_name $BX 101 $WZ)" "industrialforegoingsouls:soul_laser_base"
echo "  the laser base refuses a waterlogged state by the game's own parser"
# Back to creative for the crafting phase, which ran that way before this phase existed.
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null

echo "== S: the laser base's menu lists the catalyst and the two augment slots =="
# The gap this slice closes, from notes.md §7: "The augment slots have no screen. Upstream's two
# slots are Titanium's GUI; this port seats and returns them by right-click. A player cannot see the
# slots without reading /industrialforegoingsouls info."
#
# The machine now declares a container of three slots (the catalyst at 0, Titanium's augment slots at
# 1 and 2) and a menu type of its own; the menu's three data slots are the tank, the bar's progress and
# the bar's length. `SOC = souls, progress, bar`.
#
# R killed every mob: the harvest needs a warden in the box again, and the two pipes E left beside the
# base come out, so the tank cannot move except by the machine's own harvest. R left the difficulty
# peaceful (for the breaking phases), and a warden does not survive that: back to normal here.
ctl command "difficulty normal" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((X0 + 1)) 101 0 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((X0 + 2)) 101 0 minecraft:air" >/dev/null
ctl wait 6 >/dev/null
summon_warden "$X0" 102 0
ctl command "clear @s" >/dev/null
ctl wait 8 >/dev/null

# 1. A plain right-click opens the menu, and it lists the machine's three slots.
if [ "$SELFTEST" = screen ]; then
    echo "(selftest: asserting the base opens no menu)"
    ctl close >/dev/null 2>&1 || true
    ctl wait 3
    aim_machine
    ctl interact "$X0" 101 0 west >/dev/null || fail "the click on the base failed"
    ctl wait 6 >/dev/null
    SCREEN=$(ctl state | jq -r '.screen // ""')
    [ "$SCREEN" = playing ] \
        || fail "selftest: the base opened a menu ($SCREEN), expected none"
fi
open_menu_at "$X0" 101 0 west
expect "the machine's menu slots" "$(container_slots)" 3
expect "the catalyst slot at 300" "$(container_item 300)" "empty"
expect "the first augment slot" "$(container_item 301)" \
    "industrialforegoing:efficiency_addon_tier_2"
expect "the second augment slot" "$(container_item 302)" "empty"
echo "  the menu: 3 slots; 301 holds the tier-2 addon D2 seated, 300 and 302 are empty"

# 1b. The screen's drawing, counted. The rows this closes, from notes.md §6/§7: "the screen
#     drawing the tank and the bar (`native_screen_draw`) | drawn, not asserted" and "The screen's
#     tank bar and progress arrow, drawn with `fill`/`quad`, is a named gap and is not queued". The
#     reason it was not queued ("with --offscreen there is no pixel to read") is refuted by the
#     pin's command table: --offscreen renders without a window and screenshots still work.
#     Every count is scale-free: the 4x4 marker is 16 x GUI-scale^2 pixels, so a count divided by
#     it never assumes a scale.
echo "== S2: the screen draws the tank and the arrow, counted (0.2.8) =="
SHOT_DIR=${SHOT_DIR:-$SCRATCH/shots}
mkdir -p "$SHOT_DIR"
SHOT_COUNTS=
screen_shot() { # screen_shot NAME; sets SHOT_COUNTS="TANK PROG HEAD MARKER BG"
    ctl screenshot "$SHOT_DIR/$1.png" >/dev/null || fail "the screenshot $1 failed (offscreen renderer)"
    # Not in a command substitution: `fail` must leave the script, not a subshell.
    SHOT_COUNTS=$(python3 "$PORT/tools/parse_gui.py" "$SHOT_DIR/$1.png") \
        || fail "the screenshot $1 cannot be counted"
}
# The tank cannot move here (no lens seated, no pipe beside the base), so the operator command sets
# it exactly and the fill it should draw is arithmetic, not a race. The readout runs with the menu
# closed (a chat command with a container open is not what this leg is about), then the menu opens
# for the shot alone.
set_tank() { # set_tank N
    close_menu
    say "industrialforegoingsouls souls $X0 101 0 $1"
    ctl wait 10 >/dev/null
    info $BASE_POS
    open_menu_at "$X0" 101 0 west
}
set_tank 0
screen_shot screen-tank-0
read TANK0 PROG0 HEAD0 MARK0 BG0 <<<"$SHOT_COUNTS"
[ "$MARK0" -gt 0 ] || fail "the screen's scale marker is not drawn"
[ "$TANK0" = 0 ] || fail "an empty tank drew $TANK0 fill pixels, expected 0"
echo "  an empty tank: tank 0 px, background $BG0, marker $MARK0"
set_tank 675
P_BEFORE=$MENU_PROGRESS
BAR_NOW=$MENU_BAR
screen_shot screen-tank-half
read TANK1 PROG1 HEAD1 MARK1 BG1 <<<"$SHOT_COUNTS"
close_menu
info $BASE_POS
P_AFTER=$MENU_PROGRESS
[ "$TANK1" -gt 0 ] || fail "a half tank drew no fill pixels"
# 675 of the capacity is that fraction of the 60-px bar (30 x 8 GUI px at 1350), and the marker
# is 16 x scale^2: TANK1 x 16 = width x 8 x MARK1, with no GUI scale assumed anywhere.
EXP_T=$((60 * 675 / CAP))
[ "$((TANK1 * 16))" = "$((EXP_T * 8 * MARK1))" ] \
    || fail "the half tank drew $TANK1 px for marker $MARK1, expected $EXP_T x 8 GUI px"
# The two bars' whole area is accounted for: background + both fills = (60x8 + 44x6) GUI px.
[ "$(((BG1 + TANK1 + PROG1) * 16))" = "$((744 * MARK1))" ] \
    || fail "the bars are not fully drawn: bg $BG1 + tank $TANK1 + progress $PROG1 for marker $MARK1"
[ "$HEAD1" -gt 0 ] || fail "the arrow head is not drawn"
# The shaft is drawn from the progress the screen was handed, but the bar ticks every tick and a
# shot spans many of them (run 49902367196 read 38 GUI px between two equal reads a whole 16-tick
# cycle apart, so an exact width cannot be pinned to one number). What is asserted is what is
# sound: it drew, its area is a whole number of GUI pixels (the marker's own arithmetic), and it
# never exceeds the 44 x 6 shaft.
[ "$P_BEFORE" -gt 0 ] || fail "the progress read 0 before the shot: nothing to assert"
[ "$PROG1" -gt 0 ] || fail "the arrow drew nothing while the progress read $P_BEFORE/$BAR_NOW"
[ "$((PROG1 * 16 % (6 * MARK1)))" = 0 ] \
    || fail "the arrow's $PROG1 px is not a whole number of GUI pixels (marker $MARK1)"
[ "$((PROG1 * 16))" -le "$((44 * 6 * MARK1))" ] \
    || fail "the arrow drew $PROG1 px, more than the 44 x 6 GUI px shaft (marker $MARK1)"
echo "  a half tank: tank $TANK1 px, arrow $PROG1 px (progress $P_AFTER..$P_BEFORE/$BAR_NOW), head $HEAD1, marker $MARK1"
if [ "$SELFTEST" = gui ]; then
    echo "(selftest: asserting the half tank and the arrow drew no fill)"
    [ "$TANK1" = 0 ] || fail "selftest: the tank fill is $TANK1 pixels at 675 souls, expected 0"
    [ "$PROG1" = 0 ] || fail "selftest: the arrow fill is $PROG1 pixels at progress $P_BEFORE, expected 0"
fi

# 2. The lens goes in through the catalyst slot — the GUI's own path, not a click on the block.
close_menu
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 8 >/dev/null
hand_off
open_menu_at "$X0" 101 0 west
FROM=$(slot_with industrialforegoing:blue_laser_lens)
[ -n "$FROM" ] || fail "the lens is in no inventory slot of the open menu"
put_stack "$FROM" 300
expect "the lens the menu put in the catalyst" "$(container_item 300)" \
    "industrialforegoing:blue_laser_lens"
expect "the catalyst's one item" "$(container_count 300)" 1
close_menu
info $BASE_POS
expect "the lens the menu seated" "$LENS" "industrialforegoing:blue_laser_lens"
echo "  slot 300 now holds the lens the menu seated"

# 3. The menu's data slots are the tank and the bar, and they move with the harvest: the warden is
#    in the box, the lens is in the catalyst, and the tank's readout and the data slot agree (both
#    are read in one command, so no tick can pass between them).
info $BASE_POS
SOULS_BEFORE=$SOULS
MENU_BEFORE=$MENU_SOULS
expect "the data slot tank before the wait" "$MENU_SOULS" "$SOULS"
expect "the data slot progress before the wait" "$MENU_PROGRESS" "$PROGRESS"
expect "the data slot bar before the wait" "$MENU_BAR" "$PROGRESS_MAX"
ctl wait 40 >/dev/null
info $BASE_POS
[ "$MENU_SOULS" -ge "$((MENU_BEFORE + 2))" ] \
    || fail "the menu's tank data slot read $MENU_SOULS after 40 ticks, expected at least $((MENU_BEFORE + 2))"
expect "the tank the machine read" "$SOULS" "$MENU_SOULS"
expect "the data slot progress after the wait" "$MENU_PROGRESS" "$PROGRESS"
expect "the data slot bar after the wait" "$MENU_BAR" "$PROGRESS_MAX"
[ "$PROGRESS" -le "$PROGRESS_MAX" ] || fail "the bar reads $PROGRESS/$PROGRESS_MAX"
echo "  the harvest through the menu-seated lens: souls $SOULS_BEFORE -> $SOULS, the data slots [$MENU_SOULS, $MENU_PROGRESS, $MENU_BAR]"

# 4. A second efficiency addon is refused by the menu's augment slots, the occupied one and the empty
#    one alike: `canAcceptAugment` holds one, so the addon stays on the cursor. The second one is the
#    *tier 1* addon: clicking the very same item into a slot that holds it takes the pin's same-item
#    merge path (vanilla's top-up, which ignores `may_place`), so a like-for-like click would empty
#    the slot instead of showing the refusal.
ctl command "give @s industrialforegoing:efficiency_addon_tier_1 1" >/dev/null
ctl wait 8 >/dev/null
hand_off
open_menu_at "$X0" 101 0 west
FROM=$(slot_with industrialforegoing:efficiency_addon_tier_1)
[ -n "$FROM" ] || fail "the tier-1 addon is in no inventory slot of the open menu"
ctl click-slot "$FROM" >/dev/null
ctl wait 3
echo "  after picking the tier-1 addon up: carried $(carried_item), 301 $(container_item 301)"
ctl click-slot 301 >/dev/null
ctl wait 4
expect "the occupied augment slot after the refused click" "$(container_item 301)" \
    "industrialforegoing:efficiency_addon_tier_2"
expect "the tier-1 addon the refused click left on the cursor" "$(carried_item)" \
    "industrialforegoing:efficiency_addon_tier_1"
ctl click-slot 302 >/dev/null
ctl wait 4
expect "the empty augment slot after the refused click" "$(container_item 302)" "empty"
expect "the tier-1 addon still on the cursor" "$(carried_item)" \
    "industrialforegoing:efficiency_addon_tier_1"
ctl click-slot "$FROM" >/dev/null
ctl wait 3
close_menu
expect "the refused addon back in the inventory" "$(held industrialforegoing:efficiency_addon_tier_1)" 1
echo "  a second efficiency addon is refused by both augment slots and stays on the cursor"

# 5. The differential: the same click opens a *vanilla* barrel's 27-slot chest menu, so the 3 slots
#    that show the machine's own catalyst and augments are this package's, not the harness's.
ctl command "execute in minecraft:the_end run setblock $((X0 + 4)) 101 -3 minecraft:barrel" >/dev/null
ctl wait 6 >/dev/null
open_menu_at $((X0 + 4)) 101 -3 west
expect "the vanilla barrel's menu slots" "$(container_slots)" 27
expect "the barrel's first slot" "$(container_item 300)" "empty"
close_menu
echo "  a vanilla barrel beside it opens 27 chest slots where the machine's menu has 3"

echo "== K: the carried recipes craft, and the carry is not vacuous =="
ctl command "execute in minecraft:the_end run fill 216 100 6 222 100 12 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 216 101 6 222 104 12 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock 219 101 10 minecraft:crafting_table" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 218.5 101 10.5" >/dev/null
ctl wait 12 >/dev/null
[ "$(block_name 219 101 10)" = "minecraft:crafting_table" ] || fail "the crafting table did not place"
python3 "$PORT/tools/craft_recipe.py" "$SOCK" "$CTL" 219 101 10 \
    || fail "the carried shaped recipes did not craft"

echo "== L: each block drops itself when broken in survival =="
# Peaceful from here to the end of the breaking phases: an Enderman that wandered into the arena
# killed the player mid-break on 2026-11-22, which is a harness accident, not a port failure.
ctl command "difficulty peaceful" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 1 >/dev/null
# The pipe goes on a pedestal at eye level: its shape is the engine's chorus-plant cross, a six-pixel
# column, and a floor-level one is missed by a crosshair that has to drop 1.1 blocks over 1.5.
ctl command "execute in minecraft:the_end run setblock 191 101 -8 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock 191 102 -8 industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 8 >/dev/null
expect "the pedestal pipe" "$(block_name 191 102 -8)" "industrialforegoingsouls:soul_network_pipe"
for spec in "soul_laser_base $X0 101 0 2" "soul_network_pipe 191 102 -8 2" "soul_surge $AX 102 -1 2"; do
    set -- $spec
    local_id="industrialforegoingsouls:$1"
    x=$2; y=$3; z=$4; back=$5
    ctl command "execute in minecraft:the_end run tp @s $((x - back)).5 $y $z.5" >/dev/null
    ctl wait 8 >/dev/null
    if ! BROKEN=$(ctl break "$x" "$y" "$z" 2>&1); then
        fail "breaking $local_id failed: $BROKEN"
    fi
    echo "  break $local_id: $(echo "$BROKEN" | jq -c '{block, drops}')"
    [ "$(echo "$BROKEN" | jq -r --arg id "$local_id" '.drops[$id] // 0')" -ge 1 ] \
        || fail "a broken $local_id dropped nothing: $(echo "$BROKEN" | jq -c '.drops')"
done
echo "  the three blocks drop themselves"

echo "== P: a broken machine carries its contents on its own item =="
# The gap 0.2.1 recorded: a Soul Laser Base used to lose its seated lens and efficiency addon when
# a player broke it. `block_drops` writes a fresh `minecraft:block_entity_data` payload on the drop
# and the item's placement hook merges it back, clamped. An empty machine's item stays plain.
RX=$((X0 - 4))
EX=$((X0 - 4))
PX=$((X0 - 1))
ctl command "gamemode survival @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
ctl wait 20 >/dev/null

ctl command "execute in minecraft:the_end run setblock $RX 101 9 industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 8 >/dev/null
[ "$(block_name "$RX" 101 9)" = "industrialforegoingsouls:soul_laser_base" ] \
    || fail "the carrying machine did not place at $RX,101,9"
# The lens and the augment go in by click, as phases C and D2 seat them.
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 6 >/dev/null
ctl select industrialforegoing:blue_laser_lens >/dev/null 2>&1 || fail "the lens is not in the hotbar"
aim_block "$RX" 101 9
click_held "the lens on the carrying machine"
ctl wait 6 >/dev/null
ctl command "give @s industrialforegoing:efficiency_addon_tier_2 1" >/dev/null
ctl wait 6 >/dev/null
ctl select industrialforegoing:efficiency_addon_tier_2 >/dev/null 2>&1 \
    || fail "the efficiency addon is not in the hotbar"
aim_block "$RX" 101 9
click_held "the efficiency addon"
ctl wait 6 >/dev/null
say "industrialforegoingsouls souls $RX 101 9 30"
# One plain bar later the augment has rescaled the bar to 16; no warden is in range (they were
# killed above), so the tank keeps the seeded 30.
ctl wait 26 >/dev/null
info "$RX" 101 9
expect "the bar the augment rescales before the break" "$PROGRESS_MAX" 16
expect "the tank before the break" "$SOULS" 30
expect "the lens before the break" "$LENS" "industrialforegoing:blue_laser_lens"
expect "the augment before the break" "$EFFICIENCY" "0.80"
KEPT_SOULS=$SOULS
KEPT_PROGRESS=$PROGRESS
echo "  before the break: souls $SOULS, progress $PROGRESS/$PROGRESS_MAX, lens $LENS, efficiency $EFFICIENCY"
# The machine's own contents must not spill as items: the lens and the augment travel on the drop.
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
break_and_collect "$RX" 101 9 industrialforegoingsouls:soul_laser_base
CARRY=$(carry_line)
[ -n "$CARRY" ] || fail "no /data get reply for the picked-up machine: $(ctl messages 8 | jq -c '.chat')"
echo "  $CARRY" >&2
eval "$(python3 "$PORT/tools/parse_carry.py" "$CARRY" industrialforegoingsouls:soul_laser_base \
    "$KEPT_SOULS" 16 industrialforegoing:blue_laser_lens 0.8)" \
    || fail "the broken machine's item does not carry its contents: $CARRY"
[ "${ok:-0}" = 1 ] || fail "the carried payload did not parse: $CARRY"
# The container's slots travel as the payload's `carried` list, one stack a slot, so the ground gets
# neither: the engine's own container spill found the slots empty (the break moved them aside).
expect "the lens the break did not spill" "$(held industrialforegoing:blue_laser_lens)" 0
expect "the addon the break did not spill" "$(held industrialforegoing:efficiency_addon_tier_2)" 0
case "$items" in
    *industrialforegoing:blue_laser_lens*industrialforegoing:efficiency_addon_tier_2*) ;;
    *) fail "the payload's carried list is '$items', expected the lens (slot 0) then the addon (slot 1)" ;;
esac
echo "  the drop carries souls $souls, progress $progress/$bar, and the stacks [$items]"
# … and placing it back puts the machine together again.
place_kept "$RX" 101 9 industrialforegoingsouls:soul_laser_base
info "$RX" 101 9
if [ "$SELFTEST" = carry ]; then
    echo "(selftest: asserting the restored machine kept nothing)"
    expect "selftest: the restored tank" "$SOULS" 0
    expect "selftest: the restored lens" "$LENS" "none"
fi
expect "the restored tank" "$SOULS" "$KEPT_SOULS"
expect "the restored bar" "$PROGRESS_MAX" 16
expect "the restored lens" "$LENS" "industrialforegoing:blue_laser_lens"
expect "the restored augment" "$EFFICIENCY" "0.80"
[ "$PROGRESS" -ge 1 ] && [ "$PROGRESS" -le 16 ] \
    || fail "the restored progress is $PROGRESS, outside the 16-tick bar (a plain machine reads 20)"
echo "  placed back: souls $SOULS, progress $PROGRESS/16, lens $LENS, efficiency $EFFICIENCY"

# The counterfactual: a machine holding nothing drops a plain item, and places as a fresh one.
ctl command "execute in minecraft:the_end run setblock $EX 101 11 industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 8 >/dev/null
info "$EX" 101 11
expect "the empty machine's tank" "$SOULS" 0
expect "the empty machine's lens" "$LENS" "none"
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
break_and_collect "$EX" 101 11 industrialforegoingsouls:soul_laser_base
CARRY=$(carry_line)
[ -n "$CARRY" ] || fail "no /data get reply for the picked-up empty machine"
echo "  $CARRY" >&2
eval "$(python3 "$PORT/tools/parse_carry.py" "$CARRY" none)" \
    || fail "an empty machine's item carries a payload: $CARRY"
[ "${ok:-0}" = 1 ] || fail "the empty drop did not parse: $CARRY"
place_kept "$EX" 101 11 industrialforegoingsouls:soul_laser_base
info "$EX" 101 11
expect "the empty machine's tank after its break" "$SOULS" 0
expect "the empty machine's lens after its break" "$LENS" "none"
expect "the empty machine's bar after its break" "$PROGRESS_MAX" 20
expect "the empty machine's augment" "$EFFICIENCY" "1.00"
echo "  an empty machine's item: no payload, and it places as a fresh machine"

# The same rule for the other two machines: a pipe keeps its own souls and a surge its bought ticks.
ctl command "execute in minecraft:the_end run setblock $PX 101 9 industrialforegoingsouls:soul_network_pipe" >/dev/null
ctl wait 10 >/dev/null
say "industrialforegoingsouls souls $PX 101 9 3"
ctl wait 6 >/dev/null
info "$PX" 101 9
expect "the pipe's souls before the break" "$NETWORK" 3
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
break_and_collect "$PX" 101 9 industrialforegoingsouls:soul_network_pipe
CARRY=$(carry_line)
echo "  $CARRY" >&2
eval "$(python3 "$PORT/tools/parse_carry.py" "$CARRY" industrialforegoingsouls:soul_network_pipe 3)" \
    || fail "the broken pipe's item does not carry its souls: $CARRY"
[ "${ok:-0}" = 1 ] || fail "the pipe's payload did not parse: $CARRY"
place_kept "$PX" 101 9 industrialforegoingsouls:soul_network_pipe
info "$PX" 101 9
expect "the pipe's souls after its break" "$NETWORK" 3
echo "  a broken pipe's item carries its $souls souls back"

ctl command "execute in minecraft:the_end run setblock $PX 101 12 industrialforegoingsouls:soul_surge[facing=north]" >/dev/null
ctl wait 10 >/dev/null
say "industrialforegoingsouls wait $PX 101 12 120"
ctl wait 6 >/dev/null
info "$PX" 101 12
expect "the surge's bought ticks before the break" "$WAIT" 120
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
break_and_collect "$PX" 101 12 industrialforegoingsouls:soul_surge
CARRY=$(carry_line)
echo "  $CARRY" >&2
eval "$(python3 "$PORT/tools/parse_carry.py" "$CARRY" industrialforegoingsouls:soul_surge - - - - 120)" \
    || fail "the broken surge's item does not carry its ticks: $CARRY"
[ "${ok:-0}" = 1 ] || fail "the surge's payload did not parse: $CARRY"
# A pedestal of one of the mod's own surges: a surge is in both `cant_accelerate` tags, so the
# restored one above it aims at a block that may not be accelerated and keeps every tick it carried
# (`a_surge_facing_nothing_keeps_its_soul`).
ctl command "execute in minecraft:the_end run setblock $PX 101 14 industrialforegoingsouls:soul_surge[facing=north]" >/dev/null
ctl wait 6 >/dev/null
place_kept "$PX" 102 14 industrialforegoingsouls:soul_surge
info "$PX" 102 14
expect "the restored surge's facing" "$FACING" up
expect "the surge's ticks after its break" "$WAIT" 120
echo "  a broken surge's item carries its $wait bought ticks back"

echo "== Q: a second lens replaces the first, and the first comes back =="
# Upstream's one catalyst slot swaps the old lens into the player's hand; the 0.2.1 port overtook
# the saved value and ate the new lens, losing the old one with it. The click must leave exactly
# one lens in the machine and exactly one back in the player's inventory.
QX=$((X0 - 4))
QZ=13
ctl command "execute in minecraft:the_end run setblock $QX 101 $QZ industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 8 >/dev/null
[ "$(block_name "$QX" 101 "$QZ")" = "industrialforegoingsouls:soul_laser_base" ] \
    || fail "the lens-swap machine did not place at $QX,101,$QZ"
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 6 >/dev/null
ctl select industrialforegoing:blue_laser_lens >/dev/null 2>&1 || fail "the first lens is not in the hotbar"
aim_block "$QX" 101 "$QZ"
click_held "the first lens on the swap machine"
ctl wait 6 >/dev/null
info "$QX" 101 "$QZ"
expect "the first lens seated" "$LENS" "industrialforegoing:blue_laser_lens"
expect "the first lens taken from the hand" "$(held industrialforegoing:blue_laser_lens)" 0
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 6 >/dev/null
ctl select industrialforegoing:blue_laser_lens >/dev/null 2>&1 || fail "the second lens is not in the hotbar"
aim_block "$QX" 101 "$QZ"
click_held "the second lens on the swap machine"
ctl wait 6 >/dev/null
info "$QX" 101 "$QZ"
if [ "$SELFTEST" = replace ]; then
    echo "(selftest: asserting the second lens voided the first)"
    expect "selftest: the lens the swap returned" "$(held industrialforegoing:blue_laser_lens)" 0
fi
expect "the lens the swap returned" "$(held industrialforegoing:blue_laser_lens)" 1
expect "the lens still seated after the swap" "$LENS" "industrialforegoing:blue_laser_lens"
echo "  a second lens: the machine keeps one, the first is back in the inventory (held 1)"

echo "== N: the mod's readout refuses a block that is not its own =="
REFUSAL=$(ctl chat "/industrialforegoingsouls info 190 101 0" >/dev/null 2>&1; ctl wait 8 >/dev/null; ctl messages 8 | jq -r '.chat[]' | grep -m1 'not an industrialforegoingsouls block' || true)
case "$REFUSAL" in
    *"not an industrialforegoingsouls block"*) ;;
    *) fail "the readout did not refuse a vanilla position: '$REFUSAL'" ;;
esac
echo "  a vanilla position is refused by name"

echo "== M2: the parent's ore base runs this package's laser_drill_ore recipe =="
# The base and the drill are the parent package's blocks; what this package adds is the recipe the
# base's table resolves and the `deep_dark` biome tag it filters on. A one-mod game cannot host the
# package at all (the lens is the parent's), so this leg is the two-mod game `e2e-two-mod.sh` builds.
LX=200
LY=101
LZ=6
ctl command "gamemode creative @s" >/dev/null
ctl command "difficulty peaceful" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
ctl wait 8 >/dev/null
place_any $LX $LY $LZ industrialforegoing:ore_laser_base
place_drill_above $LX $LY $LZ
laser_info $LX $((LY + 1)) $LZ drill
expect "the drill's target (the base below it)" "$LD_TARGET" "[$LX, $LY, $LZ]"
expect "the drill's facing (placed while looking down)" "$LD_FACING" up
laser_info $LX $LY $LZ base
expect "the base's own table with this package's recipe" "$LA_RULES" 11
expect "the recipe files the game kept" "$LA_FILES" 11
expect "the ore in the End's own biome" "$LA_RECIPE" none
echo "  $LA_RULES/$LA_FILES recipes; no match in $LA_BIOME"
# The recipe's rarity whitelists `industrialforegoingsouls:deep_dark`, the tag this package ships,
# over a depth band; `fillbiome` makes the box deep dark and the depth setter picks the band.
ctl command "execute in minecraft:the_end run fillbiome $((LX - 8)) 96 $((LZ - 8)) $((LX + 8)) 112 $((LZ + 8)) minecraft:deep_dark" >/dev/null
lasay $LX $LY $LZ depth 0
ctl wait 8 >/dev/null
laser_info $LX $LY $LZ base
expect "the biome this package's tag names" "$LA_BIOME" minecraft:deep_dark
expect "the depth the rarity reads" "$LA_DEPTH" 0
expect "this package's recipe, resolved by the parent's own type" "$LA_RECIPE" "industrialforegoingsouls:laser_drill_ore/echo_shard"
expect "its weight" "$LA_WEIGHT" 1
echo "  $LA_BIOME at depth $LA_DEPTH: $LA_RECIPE, weight $LA_WEIGHT"
# One completed base bar, charged by one completed drill bar: 1,000 FE and the recipe's ore.
lasay $LX $LY $LZ progress 99
lasay $LX $((LY + 1)) $LZ energy 10000
lasay $LX $((LY + 1)) $LZ progress 1
ctl wait 10 >/dev/null
laser_info $LX $((LY + 1)) $LZ drill
expect "the charge the drill spent" "$LD_ENERGY" 9000
ORY=$(base_slot $LX $LY $LZ 6)
laser_info $LX $LY $LZ base
if [ "$SELFTEST" = laser ]; then
    echo "(selftest: asserting this package's ore did not appear)"
    [ "$ORY" = "empty" ] || fail "selftest: the base yielded $ORY, expected an empty output slot"
fi
expect "this package's ore in the base's output" "$ORY" "minecraft:echo_shard x1"
echo "  one base bar for the drill's 1,000 FE yielded $ORY"

echo "== W: the laser base drives a comparator: the tank on the wire (0.2.11) =="
# `SoulLaserBaseBlock.getAnalogOutputSignal` reads the tank (`souls * 15 / capacity`). The pin's
# `analog_output` hook gets no block-entity handle, so the machine's own tick mirrors its strength
# (`runtime::AnalogMirror`) and the Part reads it back; a change wakes the comparators beside it
# (`NeighbourUpdate::OutputSignal`). The rig is base -> comparator -> redstone wire -> lamp, and
# the wire's own `power` is the exact strength (a comparator's state carries only `powered`).
WX=190; WZ=-10
ctl command "execute in minecraft:the_end run fill $((WX - 1)) 101 $((WZ - 3)) $((WX + 1)) 103 $((WZ + 3)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $WX 101 $WZ industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 8 >/dev/null
expect "the base at the comparator's back" "$(block_name $WX 101 $WZ)" "industrialforegoingsouls:soul_laser_base"
ctl command "execute in minecraft:the_end run setblock $WX 101 $((WZ + 1)) minecraft:comparator[facing=north]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $WX 101 $((WZ + 2)) minecraft:redstone_wire" >/dev/null
ctl command "execute in minecraft:the_end run setblock $WX 101 $((WZ + 3)) minecraft:redstone_lamp" >/dev/null
ctl wait 10 >/dev/null
echo "  the rig: $(ctl block $WX 101 $((WZ + 1)) | jq -r '.state') | $(ctl block $WX 101 $((WZ + 2)) | jq -r '.state') | $(ctl block $WX 101 $((WZ + 3)) | jq -r '.state')"
# An empty tank is no signal: the wire reads 0 and the lamp is dark.
expect "the empty base: the wire's power" "$(block_prop $WX 101 $((WZ + 2)) power)" 0
expect "the empty base: the comparator powered" "$(block_prop $WX 101 $((WZ + 1)) powered)" false
expect "the empty base: the lamp lit" "$(block_prop $WX 101 $((WZ + 3)) lit)" false
echo "  an empty base: the comparator reads nothing, the wire 0, the lamp dark"
# Half a tank is 675 * 15 / 1350 = 7, the formula's own number.
say "industrialforegoingsouls souls $WX 101 $WZ 675"
ctl wait 12 >/dev/null
info $WX 101 $WZ
expect "the seeded tank" "$SOULS" 675
expect "the half tank: the wire's power" "$(block_prop $WX 101 $((WZ + 2)) power)" 7
expect "the half tank: the comparator powered" "$(block_prop $WX 101 $((WZ + 1)) powered)" true
expect "the half tank: the lamp lit" "$(block_prop $WX 101 $((WZ + 3)) lit)" true
echo "  at 675 souls: the wire reads 7, the comparator is powered, the lamp is lit"
SHOT_DIR=${SHOT_DIR:-$SCRATCH/shots}
mkdir -p "$SHOT_DIR"
ctl command "execute in minecraft:the_end run tp @s $WX.5 101 $((WZ + 6)).5" >/dev/null
ctl look-at-block $WX 101 $((WZ + 2)) south >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl screenshot "$SHOT_DIR/comparator-675.png" >/dev/null || fail "the comparator screenshot failed"
[ -s "$SHOT_DIR/comparator-675.png" ] || fail "the comparator screenshot is empty"
if [ "$SELFTEST" = comparator ]; then
    echo "(selftest: asserting no signal at 675 souls, which the tank's own formula must refute)"
    [ "$(block_prop $WX 101 $((WZ + 2)) power)" = 0 ] || fail "selftest: the wire at 675 souls reads power $(block_prop $WX 101 $((WZ + 2)) power), expected 0"
fi
# The value follows the tank: drained, the wire is 0 again and the lamp goes dark (four ticks later).
say "industrialforegoingsouls souls $WX 101 $WZ 0"
ctl wait 14 >/dev/null
expect "the drained base: the wire's power" "$(block_prop $WX 101 $((WZ + 2)) power)" 0
expect "the drained base: the lamp lit" "$(block_prop $WX 101 $((WZ + 3)) lit)" false
echo "  drained: the wire 0, the lamp dark again (the mirror follows the tank)"

echo "== T: the config file — the machines run the numbers in it (0.2.5) =="
# The package declares `config/industrialforegoingsouls/config.json` (`register_configs`), so the
# game writes the template at startup when the file is missing. The launch runs from this scratch
# root, so the instance's config folder is beside the world, not under $HORIZON_HOME.
CONFIG_FILE=$SCRATCH/config/industrialforegoingsouls/config.json
[ -f "$CONFIG_FILE" ] || fail "the package did not have the game write $CONFIG_FILE"
for key in soul_storage max_progress kill_warden damage_per_operation souls_per_operation \
           soul_time acceleration_tick entities_acceleration_tick block_acceleration_tick \
           random_tick_acceleration_chance soul_per_pipe pipes_particles; do
    grep -q "\"$key\"" "$CONFIG_FILE" \
        || fail "the written config names no $key: $(tr -d '\n' < "$CONFIG_FILE")"
done
grep -q '"soul_storage": 1350' "$CONFIG_FILE" || fail "the template is not the jar's tank"
grep -q '"souls_per_operation": 2' "$CONFIG_FILE" || fail "the template is not the jar's yield"
echo "  the game wrote the template: all twelve keys, soul_storage 1350, souls_per_operation 2"

# The tuned file goes in **before** the launch that reads it. It names two keys and leaves the other
# ten alone, so the partial-file rule is proven as well.
mkdir -p "$(dirname "$CONFIG_FILE")"
cat > "$CONFIG_FILE" <<'JSON'
{
  "soul_storage": 500,
  "souls_per_operation": 5
}
JSON
echo "  tuned file: $(tr -d ' \n' < "$CONFIG_FILE")"
ctl quit >/dev/null 2>&1 || true
sleep 3
launch
# Phase M2 left the world at `peaceful`, where a warden cannot be summoned ("Monsters cannot be
# summoned in Peaceful difficulty"): the harvest this phase needs is a monster.
ctl command "difficulty normal" >/dev/null
ctl wait 4 >/dev/null
arena
WANT_CAP=500
WANT_OP=5
if [ "$SELFTEST" = config ]; then
    echo "(selftest: asserting the untouched defaults, which a tuned file must not produce)"
    WANT_CAP=1350
    WANT_OP=2
fi
ctl command "execute in minecraft:the_end run setblock $BASE_POS industrialforegoingsouls:soul_laser_base" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name $BASE_POS)" = "industrialforegoingsouls:soul_laser_base" ] \
    || fail "the laser base did not place after the tuned launch"
summon_warden "$X0" 102 0
ctl command "give @s industrialforegoing:blue_laser_lens 1" >/dev/null
ctl wait 8 >/dev/null
ctl select industrialforegoing:blue_laser_lens >/dev/null 2>&1 || fail "the lens is not in the hotbar"
aim_machine
click_held "the lens on the machine"
ctl wait 8 >/dev/null
info $BASE_POS
expect "the lens seated under the tuned config" "$LENS" "industrialforegoing:blue_laser_lens"
case "$WARDEN" in
    none) fail "no warden in the box under the tuned config (is the difficulty peaceful?)" ;;
    *) ;;
esac
# The tank is the configured one: the `souls` command clamps to it, and the bar is still the default
# twenty because the file did not name `max_progress`.
say "industrialforegoingsouls souls $BASE_POS 900"
ctl wait 10 >/dev/null
info $BASE_POS
expect "the tank's capacity, from the config in force" "$CAP" "$WANT_CAP"
expect "the 900 souls the configured tank clamps to" "$SOULS" "$WANT_CAP"
expect "the bar the partial file left at the default" "$PROGRESS_MAX" 20
expect "the menu's data slot carrying the tank" "$MENU_SOULS" "$WANT_CAP"
echo "  seeds 900: souls $SOULS/$CAP, bar $PROGRESS_MAX (the file named no max_progress)"
# One operation's yield: empty the tank, then read it on the first tick it moves. The next operation
# is twenty ticks away, so a read a couple of ticks later is exactly one operation's souls.
say "industrialforegoingsouls souls $BASE_POS 0"
ctl wait 4 >/dev/null
FOUND=0
SEEN=0
for _ in $(seq 1 40); do
    say "industrialforegoingsouls info $BASE_POS"
    ctl wait 2 >/dev/null
    INFO_LINE=$(ctl messages 6 | jq -r '.chat[]' | grep -m1 -E '^Soul Laser Base at' || true)
    [ -n "$INFO_LINE" ] || continue
    eval "$(python3 "$PORT/tools/parse_info.py" "$INFO_LINE")"
    [ "${ok:-0}" = 1 ] || continue
    if [ "$SOULS" -gt 0 ]; then FOUND=1; SEEN=$SOULS; break; fi
done
[ "$FOUND" = 1 ] || fail "80 ticks with a lens and a warden stored no souls"
expect "the souls one operation stores, from the config in force" "$SEEN" "$WANT_OP"
echo "  the first operation stored $SEEN souls (the file names souls_per_operation $WANT_OP)"

echo "PASS: the three blocks register, place and read back and an unknown id is refused; the Soul Laser Base makes no souls in 60 ticks with a warden in range and no lens, and with the blue lens seated it turns every 20 ticks into 4 damage on the warden and 2 souls in a 1,350 tank, and taking the lens out through the machine's menu freezes the tank; a seated efficiency addon of 0.80 rescales the bar to 16 after one operation and ten of them fit a 160-tick window where the plain bar fits eight, a speed addon is refused and stays in the hand; the machine's own menu opens on a plain right-click with three slots (the catalyst and Titanium's two augment slots) and three data slots that carry the tank and the bar, the lens seated through slot 300 makes souls (a vanilla barrel's 27-slot chest menu is the differential), and a second efficiency addon is refused by the menu's slot rules and stays on the cursor; the Soul Pipe pulls 4 souls a tick out of the machine into a network of 4 souls a pipe (4/4 with one, 8/8 with two), and its shape joins the side of a pipe and the side of a laser base (a soul handler) where plain stone on the same side joins nothing, with the base's own state carrying no pipe property; the Soul Surge on the wheat's north face spends one soul, burns 300 accelerated ticks, random-ticks the block it is mounted on until a wheat grows where random_tick_speed 0 means the control wheat cannot, and stops while powered; the three carried recipes craft from the parent's tags and this port's c:stones with the ingredients consumed and the grid empty, a grid of vanilla stand-ins crafts nothing, and each block drops itself when broken; a Soul Laser Base broken in survival with a blue lens and an efficiency addon inside drops an item whose minecraft:block_entity_data carries the tank, the bar, the lens and the augment, and placing it back restores souls 30, a 16-tick bar, lens industrialforegoing:blue_laser_lens and augments efficiency 0.80, while an empty machine's item carries no payload and places as a fresh 20-tick machine; a broken pipe's item carries its 3 souls and a broken surge's its 120 bought ticks back; a second blue lens swaps with the seated one, which comes back to the player's inventory instead of being voided; and the parent's ore laser base reads an 11-recipe table, resolves this package's echo-shard recipe only in the deep_dark this package's tag names, and produces one minecraft:echo_shard from one completed bar of the drill's 1,000 FE; and waterlogging is the state's: a fresh pipe reads waterlogged false, a water bucket fills it to true and leaves the empty bucket in the hand, the waterlogged pipe still pulls the laser base 50 -> 46 into a 4/4 network, an empty bucket drains it back to false and hands the water bucket over, a surge set to facing=north,waterlogged=true reads both properties back and still spends a soul on 300 ticks where a dry one reads false, and the laser base, which upstream does not waterlog, refuses the property by the game's own parser; and the package's config file config/industrialforegoingsouls/config.json is written with the jar's twelve defaults when it is missing, and read once before the machines tick: with soul_storage 500 and souls_per_operation 5 in it the same machine reads souls 5/500 and stores 5 an operation where the untuned run reads 2 out of 1,350; and the Soul Surge's own block states are written from its tick without losing its block entity: enabled follows a redstone block and the connection booleans follow a pipe in front, east and above (stone on the same sides reads false), and the wait counter written before those writes still reads back after them, then falls once the surge is unpowered; and the Soul Pipe's client animation makes sculk souls along every axis the pipe joins at both ends, the client's own particle counter growing at a chance of 1.0 and standing still at 0.0; and the laser base drives a comparator: its half tank (675 souls) puts the wire behind it at power 7 and lights the lamp, while an empty base and a drained one leave the wire at 0 and the lamp dark"
