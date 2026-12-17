#!/usr/bin/env bash
# The hosted half of tools/e2e.sh: the two-mod game and the package checks.
#
# Sourced by tools/e2e.sh only when LAUNCHER is set (the GitHub Actions e2e job).
# On the hosted runner the workflow builds a one-mod game from this branch
# (`template-pipeline.yml` `native-build "$PWD"`), but this port cannot load
# without its parent: the Soul Laser Base resolves
# `industrialforegoing:blue_laser_lens` at registration and the carried
# `laser_drill_ore/echo_shard` recipe is the parent's type. A game without the
# parent answers `industrialforegoingsouls requires missing mod
# industrialforegoing` and stops.
#
# So on a hosted run the pair is built here the way tools/e2e-two-mod.sh builds
# it locally: one bundle folder holding both mod trees, `native-build <folder>`,
# then the newest `native-<pin7>-*` version that carries both mods is exported
# and becomes GAME/CTL. The parent tree is cloned from its published repository
# (AdLf0208/industrialforegoing, main) because a hosted workspace only carries
# this port's bytes; the parent is the sibling port and is not edited here.
#
# hosted_package_checks runs the package read-backs (`cargo horizon-mod check`,
# `fits`) when the workflow's package-build step has left the tool and the
# built .hmod in the workspace; their exit lines are part of the transcript.

hosted_prepare_two_mod() {
    local pin7 tag d bundle parent versions export_dir export_root
    pin7=$(python3 -c "import tomllib;print(tomllib.load(open('$PORT/horizon-mod.toml','rb'))['native']['horizon'][:7])")
    export_root=$(dirname "$GAME")
    [ -f "$export_root/native-mods.json" ] || return 0
    if python3 - "$export_root/native-mods.json" <<'PY'
import json, sys
mods = {m["id"] for m in json.load(open(sys.argv[1])).get("mods", [])}
sys.exit(0 if "industrialforegoing" in mods else 1)
PY
    then
        echo "  the hosted game already carries the parent (industrialforegoing)"
        return 0
    fi
    [ -n "${E2E_DATA:-}" ] || { echo "FAIL: E2E_DATA is unset on a hosted run" >&2; return 1; }
    mkdir -p "$E2E_TMP"
    parent=$E2E_TMP/parent-industrialforegoing
    if [ ! -f "$parent/horizon-mod.toml" ]; then
        rm -rf "$parent"
        git clone --depth 1 --quiet https://github.com/AdLf0208/industrialforegoing.git "$parent" \
            || { echo "FAIL: cannot clone the parent port (AdLf0208/industrialforegoing)" >&2; return 1; }
    fi
    bundle=$E2E_TMP/two-mod-bundle
    rm -rf "$bundle"
    mkdir -p "$bundle/industrialforegoing" "$bundle/industrialforegoingsouls"
    rsync -a --exclude .git --exclude .horizon --exclude target --exclude '*.hmod' --exclude '*.hnmod' \
        "$parent/" "$bundle/industrialforegoing/"
    rsync -a --exclude .git --exclude .horizon --exclude target --exclude '*.hmod' --exclude '*.hnmod' \
        "$PORT/" "$bundle/industrialforegoingsouls/"
    echo "  native-build of the pair (the parent is a runtime dependency, not a dev mod)"
    if ! XDG_DATA_HOME="$HOSTED_DATA_HOME" XDG_CONFIG_HOME="$HOSTED_CONFIG_HOME" \
            "$LAUNCHER" native-build "$bundle" --instance "${HORIZON_E2E_INSTANCE:-e2e}" --trust-native-code --json \
            > "$E2E_TMP/native-build-two-mod.log" 2>&1; then
        tail -n 30 "$E2E_TMP/native-build-two-mod.log" >&2
        echo "FAIL: the launcher could not build the two-mod pair" >&2
        return 1
    fi
    versions=$E2E_DATA/horizon-launcher/versions
    tag=""
    for d in $(ls -1dt "$versions"/native-"$pin7"-* 2>/dev/null); do
        if python3 - "$d/native-mods.json" <<'PY'
import json, sys
mods = {m["id"] for m in json.load(open(sys.argv[1])).get("mods", [])}
sys.exit(0 if {"industrialforegoing", "industrialforegoingsouls"} <= mods else 1)
PY
        then tag=$(basename "$d"); break; fi
    done
    [ -n "$tag" ] || { echo "FAIL: native-build reported success but no version carries both mods" >&2; return 1; }
    export_dir=$E2E_TMP/two-mod-export
    rm -rf "$export_dir"
    mkdir -p "$export_dir"
    local f
    for f in "$versions/$tag"/horizon-client "$versions/$tag"/horizon-ctl "$versions/$tag"/lib*.so \
             "$versions/$tag"/horizon-wasm-std.wasm "$versions/$tag"/research-lock.json "$versions/$tag"/PLAY.txt; do
        [ -e "$f" ] && cp -a "$f" "$export_dir/"
    done
    cp -a "$versions/$tag/horizon-native-mods" "$export_dir/"
    cp -a "$versions/$tag/native-mods.json" "$export_dir/"
    GAME=$export_dir/horizon-client
    CTL=$export_dir/horizon-ctl
    echo "  the hosted pair: $tag -> $export_dir"
    python3 -c "import json;print('  carries:', ', '.join(m['id']+' '+m['version'] for m in json.load(open('$export_dir/native-mods.json'))['mods']))"
}

hosted_package_checks() {
    [ -f "$PORT/industrialforegoingsouls.hmod" ] || return 0
    [ -x "$PORT/.hmod-tool/cargo-horizon-mod" ] || return 0
    local hmod=$PORT/industrialforegoingsouls.hmod
    export PATH="$HOME/.cargo/bin:$PORT/.hmod-tool:$PATH"
    echo "== hosted package checks (cargo-horizon-mod on the built .hmod) =="
    echo "  package: $hmod ($(stat -c %s "$hmod") bytes, sha256 $(sha256sum "$hmod" | cut -d' ' -f1))"
    set +e
    env -u HORIZON_SDK_BASE cargo horizon-mod check "$hmod"
    echo "CHECK_EXIT:$?"
    env -u HORIZON_SDK_BASE cargo horizon-mod fits "$hmod" --build "$(python3 -c "import tomllib;print(tomllib.load(open('$PORT/horizon-mod.toml','rb'))['native']['horizon'][:7])")"
    echo "FITS_EXIT:$?"
    set -e
}
