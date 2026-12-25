#!/bin/sh
# R06-AC-1: the display selection keeps a usable framebuffer, prepares native
# graphics on S3 when needed, reports a failed setup and leaves other adapters
# alone. Runs startx, the generated rcS coldplug block and the generated
# ISOLINUX config against a fake /sys and /dev with PATH doubles.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
fails=0
ok()   { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; fails=$((fails+1)); }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/R06.XXXXXX") || { echo "FAIL: mktemp"; exit 1; }
trap 'rm -rf "$TMP"' EXIT INT TERM

STUBS="$TMP/stubs"
mkdir -p "$STUBS"
stub() { cat > "$STUBS/$1"; chmod +x "$STUBS/$1"; }

# ---- startx ----------------------------------------------------------------
# modprobe: log the call; loading s3fb makes fb0 appear, unless FAKE_LOAD says
# the load fails (fail) or the driver binds nothing (nofb).
stub modprobe <<'EOF'
#!/bin/sh
echo "$*" >> "$S/modprobe.log"
case " $* " in *" s3fb "*) ;; *) exit 0 ;; esac
case "$FAKE_LOAD" in
    fail) echo "modprobe: ERROR: could not insert 's3fb'" >&2; exit 1 ;;
    nofb) exit 0 ;;
esac
mkdir -p "$S/sys/class/graphics/fb0"
: > "$S/dev/fb0"
echo "S3 Trio64V2/DX" > "$S/sys/class/graphics/fb0/name"
echo 16 > "$S/sys/class/graphics/fb0/bits_per_pixel"
# FAKE_LOAD=8: the native driver takes over at 8bpp
if [ "$FAKE_LOAD" = 8 ]; then echo 8 > "$S/sys/class/graphics/fb0/bits_per_pixel"; fi
EOF
# Reaching Xfbdev is the observation; it then exits, which ends startx.
stub Xfbdev <<'EOF'
#!/bin/sh
echo "$*" >> "$S/xfbdev.log"
exit 1
EOF
for c in sleep dwm st; do printf '#!/bin/sh\nexit 0\n' | stub "$c"; done
printf '#!/bin/sh\nexit 1\n' | stub pidof

# machine <name> <pci vendor> <pci device>: a fake machine with one VGA adapter
machine() {
    S="$TMP/$1"
    d="$S/sys/bus/pci/devices/0000:00:02.0"
    mkdir -p "$d" "$S/dev" "$S/tmp" "$S/proc/bus/pci" "$S/sys/class/graphics"
    echo "0x$2" > "$d/vendor"
    echo "0x$3" > "$d/device"
    echo 0x030000 > "$d/class"
    echo "pci:v0000${2}d0000${3}sv00000000sd00000000bc03sc00i00" > "$d/modalias"
    printf '0010\t%s%s\t0\n' "$2" "$3" > "$S/proc/bus/pci/devices"
    : > "$S/modprobe.log"
    : > "$S/xfbdev.log"
}
# framebuffer <name> <bpp>: the current machine already has /dev/fb0
framebuffer() {
    mkdir -p "$S/sys/class/graphics/fb0"
    : > "$S/dev/fb0"
    echo "$1" > "$S/sys/class/graphics/fb0/name"
    echo "$2" > "$S/sys/class/graphics/fb0/bits_per_pixel"
}
# run_startx [fail|nofb]: startx with its guest paths moved under the fake machine
run_startx() {
    sed -E "s#(/dev/fb|/sys|/proc|/tmp)#$S\\1#g" \
        "$ROOT/configs/overlay/app-misc/monolith-base/files/startx" > "$S/startx"
    S="$S" FAKE_LOAD="${1:-}" PATH="$STUBS:/usr/bin:/bin" sh "$S/startx" > "$S/out" 2>&1
    rc=$?
}
loaded_s3fb() { grep -qw s3fb "$S/modprobe.log"; }
started_x()   { [ -s "$S/xfbdev.log" ]; }
state() { echo "(rc=$rc modprobe='$(tr '\n' ';' < "$S/modprobe.log")' X=$(wc -l < "$S/xfbdev.log") out='$(tr '\n' ';' < "$S/out")')"; }

# case 1: an existing usable framebuffer is kept, true colour or indexed
for bpp in 16 8; do
    machine "usable$bpp" 5333 8901
    framebuffer "VESA VGA" "$bpp"
    run_startx
    if ! loaded_s3fb && started_x; then ok "R06-AC-1 S3 with a usable ${bpp}bpp framebuffer: kept, X started"
    else fail "R06-AC-1 S3 with a usable ${bpp}bpp framebuffer: kept, X started $(state)"; fi
done

# case 2: S3 with no framebuffer gets native graphics, then X
for card in "trio 8901" "virge 5631"; do
    machine "${card% *}" 5333 "${card#* }"
    run_startx
    if grep -w s3fb "$S/modprobe.log" | grep -qw 'mode_option=800x600-16' && started_x
    then ok "R06-AC-1 S3 ${card% *} without a framebuffer: loads s3fb mode_option=800x600-16, then X"
    else fail "R06-AC-1 S3 ${card% *} without a framebuffer: loads s3fb mode_option=800x600-16, then X $(state)"; fi
done

# case 3: a failed setup is reported and X is not started
for how in fail nofb; do
    machine "load-$how" 5333 8901
    run_startx "$how"
    if loaded_s3fb && [ "$rc" != 0 ] && ! started_x && grep -q '^startx:' "$S/out"
    then ok "R06-AC-1 S3 graphics setup failure ($how): reported, X not started"
    else fail "R06-AC-1 S3 graphics setup failure ($how): reported, X not started $(state)"; fi
done

# case 4: other adapters are left alone
machine other-fb 1234 1111
framebuffer "VESA VGA" 16
run_startx
if ! loaded_s3fb && started_x; then ok "R06-AC-1 non-S3 with a framebuffer: no s3fb, X started"
else fail "R06-AC-1 non-S3 with a framebuffer: no s3fb, X started $(state)"; fi
machine other-nofb 1234 1111
run_startx
if ! loaded_s3fb && ! started_x && [ "$rc" != 0 ] && grep -q '^startx:' "$S/out"
then ok "R06-AC-1 non-S3 without a framebuffer: no s3fb, failure reported"
else fail "R06-AC-1 non-S3 without a framebuffer: no s3fb, failure reported $(state)"; fi

# case 5: native s3fb at 8bpp is a failed takeover (st cannot allocate its
# colours), and stays one when startx is run again with s3fb already loaded
machine native8 5333 8901
for run in first second; do
    : > "$S/xfbdev.log"
    run_startx 8
    if [ "$rc" != 0 ] && ! started_x && grep -q '^startx:' "$S/out"
    then ok "R06-AC-1 native s3fb at 8bpp, $run run: reported, X not started"
    else fail "R06-AC-1 native s3fb at 8bpp, $run run: reported, X not started $(state)"; fi
done

# case 6: a 4bpp framebuffer on S3 that s3fb does not replace is not usable
machine vga4 5333 8901
framebuffer "VESA VGA" 4
run_startx nofb
if loaded_s3fb && [ "$rc" != 0 ] && ! started_x && grep -q '^startx:' "$S/out"
then ok "R06-AC-1 S3 left on a 4bpp framebuffer: s3fb tried, reported, X not started"
else fail "R06-AC-1 S3 left on a 4bpp framebuffer: s3fb tried, reported, X not started $(state)"; fi

# ---- coldplug --------------------------------------------------------------
# Generate /etc with build-rootfs.sh's own functions, then run rcS's coldplug
# block. The modprobe double resolves aliases and honours blacklist lines under
# -b as kmod does.
RFS="$TMP/rootfs"
{
    echo 'log_info() { :; }; log_warn() { :; }'
    for fn in create_rootfs create_etc_files; do
        sed -n "/^$fn() *{/,/^}/p" "$ROOT/scripts/build-rootfs.sh"
    done | sed "s#/configs/#$ROOT/configs/#g"
    echo 'create_rootfs; create_etc_files'
} > "$TMP/gen.sh"
ROOTFS_DIR="$RFS" BUILD_VERSION=test SOURCE_DATE_EPOCH=0 bash "$TMP/gen.sh" > "$TMP/gen.log" 2>&1

C="$TMP/coldplug"
mkdir -p "$C/bin" "$C/sys/s3" "$C/sys/nic" "$C/modules"
echo "pci:v00005333d00008901sv00000000sd00000000bc03sc00i00" > "$C/sys/s3/modalias"
echo "pci:v00008086d0000100Esv00000000sd00000000bc02sc00i00" > "$C/sys/nic/modalias"
cat > "$C/bin/modprobe" <<'EOF'
#!/bin/sh
bl=
for a in "$@"; do
    case "$a" in
        --use-blacklist) bl=1 ;;
        --*) ;;
        -*b*) bl=1 ;;
        -*) ;;
        *)
            case "$a" in
                pci:v00005333*) m=s3fb ;;
                pci:v00008086*) m=e1000 ;;
                *) m=$a ;;
            esac
            if [ -n "$bl" ] && cat "$RFS"/etc/modprobe.d/*.conf "$RFS"/lib/modprobe.d/*.conf 2>/dev/null \
                | grep -Eq "^[[:space:]]*blacklist[[:space:]]+$m([[:space:]]|\$)"; then
                continue
            fi
            echo "$m" >> "$C/loaded" ;;
    esac
done
EOF
chmod +x "$C/bin/modprobe"
: > "$C/loaded"
sed -n '/^if command -v modprobe/,/^fi$/p' "$RFS/etc/init.d/rcS" 2>/dev/null \
    | sed -E "s#\"/lib/modules/\\\$\\(uname -r\\)\"#\"$C/modules\"#; s#find /sys #find $C/sys #" > "$C/coldplug.sh"
C="$C" RFS="$RFS" PATH="$C/bin:/usr/bin:/bin" sh "$C/coldplug.sh" > "$C/out" 2>&1

if grep -qx e1000 "$C/loaded"; then ok "R06-AC-1 coldplug still loads other drivers"
else fail "R06-AC-1 coldplug still loads other drivers (loaded: $(tr '\n' ' ' < "$C/loaded"); gen: $(tail -n 3 "$TMP/gen.log" | tr '\n' ';'))"; fi
if grep -qx e1000 "$C/loaded" && ! grep -qx s3fb "$C/loaded"; then ok "R06-AC-1 coldplug defers s3fb"
else fail "R06-AC-1 coldplug defers s3fb (loaded: $(tr '\n' ' ' < "$C/loaded"))"; fi

# ---- default BIOS stanza ---------------------------------------------------
CFG="$TMP/isolinux.cfg"
{
    echo 'cat <<EOF'
    sed -n '/^cat > "\${ISO_DIR}\/isolinux\/isolinux.cfg" << EOF$/,/^EOF$/p' "$ROOT/scripts/build-iso.sh" | sed 1d
} > "$TMP/cfg.sh"
BUILD_VERSION=test bash "$TMP/cfg.sh" > "$CFG" 2>/dev/null

# append <label>: that label's APPEND line
append() { awk -v l="$1" '$1=="LABEL" {on=($2==l)} on && $1=="APPEND" {print}' "$CFG"; }
def=$(awk '$1=="DEFAULT" {print $2}' "$CFG")
if [ "$def" = linux ]; then ok "R06-AC-1 default BIOS entry is the linux text entry"
else fail "R06-AC-1 default BIOS entry is the linux text entry (DEFAULT '$def')"; fi
line=$(append "$def")
if [ -n "$line" ] && ! echo "$line" | grep -q 'vga='; then ok "R06-AC-1 default BIOS entry requests no video mode from firmware"
else fail "R06-AC-1 default BIOS entry requests no video mode from firmware ('$line')"; fi
for l in fb fb800 fb640 vga; do
    if append "$l" | grep -q 'vga='; then ok "R06-AC-1 explicit video selection '$l' stays available"
    else fail "R06-AC-1 explicit video selection '$l' stays available"; fi
done

if [ "$fails" != 0 ]; then echo "$fails failure(s)"; exit 1; fi
echo "all R06 s3-console checks passed"
