#!/bin/bash
# fnos.probe - host environment probe for downloader-gateway packaging
# Pure bash; writes report to $TRIM_PKGVAR/probe-report.txt and copies it
# to the first data-share path so the user can retrieve it from File Manager.

REPORT="${TRIM_PKGVAR:-/tmp}/probe-report.txt"

section() {
    {
        echo ""
        echo "================================================================"
        echo "== $1"
        echo "================================================================"
    } >> "$REPORT"
}

run() {
    # run <description> <command...>
    local desc="$1"; shift
    {
        echo ""
        echo "--- $desc"
        echo "\$ $*"
    } >> "$REPORT"
    "$@" >> "$REPORT" 2>&1
    echo "[exit=$?]" >> "$REPORT"
}

runcap() {
    # runcap <description> <max-lines> <command...>
    local desc="$1"; local max="$2"; shift 2
    {
        echo ""
        echo "--- $desc"
        echo "\$ $*"
    } >> "$REPORT"
    "$@" 2>&1 | head -n "$max" >> "$REPORT"
    echo "[pipe-exit=${PIPESTATUS[0]}]" >> "$REPORT"
}

try() {
    # try <description> <command...>  -- log only if command succeeds
    local desc="$1"; shift
    local out
    out=$("$@" 2>&1)
    if [ $? -eq 0 ]; then
        {
            echo ""
            echo "--- $desc"
            echo "\$ $*"
            echo "$out"
        } >> "$REPORT"
    fi
}

: > "$REPORT"

# Make sure common runtime dirs are visible even though fnOS passes no PATH
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
for d in /var/apps/*/target/bin; do
    [ -d "$d" ] && export PATH="$d:$PATH"
done

section "0. REPORT META"
{
    echo "generated_at : $(date '+%Y-%m-%d %H:%M:%S %z')"
    echo "probe_version: 1.1.0"
} >> "$REPORT"

section "1. SYSTEM INFO"
run "kernel" uname -a
runcap "os-release" 20 cat /etc/os-release
run "cpu model" grep -m1 'model name' /proc/cpuinfo
run "cpu count" nproc
run "memory" free -h
run "disk (volumes)" df -h
runcap "volume dirs" 40 ls -la /vol1 /vol2 /vol3

section "2. TRIM ENVIRONMENT"
env | grep -E '^TRIM_' | sort >> "$REPORT"

section "3. PATH"
echo "$PATH" | tr ':' '\n' >> "$REPORT"

section "4. /var/apps CONTENTS"
runcap "installed apps" 60 ls -la /var/apps/
runcap "app targets" 60 sh -c 'for d in /var/apps/*/target; do echo "$d:"; ls "$d" 2>/dev/null | head -5; done'

section "5. FFMPEG / FFPROBE DISCOVERY"
run "which ffmpeg" sh -c 'command -v ffmpeg || echo NOT_IN_PATH'
run "which ffprobe" sh -c 'command -v ffprobe || echo NOT_IN_PATH'
runcap "candidate dirs" 60 sh -c '
for d in \
    /usr/ffbin /usr/lib/ffmpeg/bin /usr/local/ffmpeg/bin /opt/ffmpeg/bin \
    /usr/bin /usr/local/bin /usr/libexec/ffmpeg/bin \
    /var/apps/*/target/bin /var/apps/*/bin; do
    for b in ffmpeg ffprobe; do
        [ -x "$d/$b" ] && echo "FOUND: $d/$b"
    done
done
echo "--- search done"'
runcap "filesystem search (bounded)" 40 sh -c '
find /usr /opt /var/apps -maxdepth 4 -name ffmpeg -type f 2>/dev/null | head -20
echo "--- find done"'

FFMPEG_BIN="$(command -v ffmpeg)"
FFPROBE_BIN="$(command -v ffprobe)"

section "6. FFMPEG CAPABILITIES"
if [ -n "$FFMPEG_BIN" ]; then
    run "ffmpeg version" "$FFMPEG_BIN" -version
    run "hwaccels" "$FFMPEG_BIN" -hide_banner -hwaccels
    runcap "hwaccel decoders" 40 sh -c '"$FFMPEG_BIN" -hide_banner -decoders 2>/dev/null | grep -iE "v4l2|vaapi|qsv|nvdec|nvdec|cuvid|rkmpp|omx|mediacodek"'
    runcap "hwaccel encoders" 40 sh -c '"$FFMPEG_BIN" -hide_banner -encoders 2>/dev/null | grep -iE "v4l2m2m|vaapi|qsv|nvenc|rkmpp|omx|mediacodec"'
    runcap "network protocols" 20 sh -c '"$FFMPEG_BIN" -hide_banner -protocols 2>/dev/null | grep -iE "https|tls|tcp|crypto|hls|dash"'
    runcap "key filters" 30 sh -c '"$FFMPEG_BIN" -hide_banner -filters 2>/dev/null | grep -wE "scale|overlay|fps|format|concat|trim|aresample|drawtext|subtitles"'
    runcap "libav codec libs" 20 sh -c '"$FFMPEG_BIN" -hide_banner -buildconf 2>/dev/null | grep -iE "nvenc|vaapi|v4l2|qsv|libx264|libx265"'
else
    echo "ffmpeg NOT found in PATH - see section 5 for candidate scan results" >> "$REPORT"
fi

section "7. FFPROBE json=compact=1 SUPPORT"
if [ -n "$FFPROBE_BIN" ]; then
    run "ffprobe version" "$FFPROBE_BIN" -version
    {
        echo ""
        echo "--- json=compact=1 test (against /dev/null)"
    } >> "$REPORT"
    out=$("$FFPROBE_BIN" -v error -show_format -show_streams -print_format json=compact=1 /dev/null 2>&1)
    rc=$?
    echo "$out" | head -5 >> "$REPORT"
    echo "[exit=$rc]" >> "$REPORT"
    # Only option-rejection errors matter; "Invalid data found" for /dev/null
    # input is normal and does NOT indicate the option is unsupported.
    if echo "$out" | grep -qiE "unrecognized option|unknown option|invalid option|option .* not found"; then
        echo "VERDICT: json=compact=1 NOT supported by this ffprobe" >> "$REPORT"
    else
        echo "VERDICT: json=compact=1 accepted (exit=$rc; input errors for /dev/null are normal)" >> "$REPORT"
    fi
else
    echo "ffprobe NOT found in PATH" >> "$REPORT"
fi

section "8. HARDWARE DEVICES"
runcap "/dev/dri" 20 ls -la /dev/dri/ 2>&1
runcap "/dev/video*" 20 sh -c 'ls -la /dev/video* 2>/dev/null || echo "no /dev/video* devices"'
runcap "render node rw test" 10 sh -c '
for n in /dev/dri/renderD128 /dev/dri/card0 /dev/video11 /dev/video0; do
    if [ -e "$n" ]; then
        if [ -r "$n" ] && [ -w "$n" ]; then echo "$n : exists, rw OK"
        else echo "$n : exists, NO rw permission ($(id))"; fi
    fi
done'
run "current user id" id

section "9. HARDWARE ENCODE TEST (v4l2m2m)"
if [ -n "$FFMPEG_BIN" ] && [ -e /dev/video11 -o -e /dev/video0 ]; then
    run "v4l2m2m encode 2s testsrc" timeout 15 sh -c '"$FFMPEG_BIN" -hide_banner -y -f lavfi -i testsrc=duration=2:size=640x360:rate=30 -c:v h264_v4l2m2m -f null - 2>&1 | tail -15'
else
    echo "skipped: no ffmpeg or no /dev/video* device" >> "$REPORT"
fi

section "10. PYTHON 3.12 RUNTIME"
PYBIN=""
for p in /var/apps/python312/target/bin/python3 /var/apps/python312/target/bin/python; do
    [ -x "$p" ] && PYBIN="$p" && break
done
if [ -n "$PYBIN" ]; then
    run "python version" "$PYBIN" --version
    run "python impl" "$PYBIN" -c 'import sys; print(sys.executable); print(sys.version)'
    run "pip available" "$PYBIN" -m pip --version
    run "venv module" "$PYBIN" -c 'import venv; print("venv OK")'
    run "ssl module" "$PYBIN" -c 'import ssl; print(ssl.OPENSSL_VERSION)'
    run "sqlite3 module" "$PYBIN" -c 'import sqlite3; print(sqlite3.sqlite_version)'
    run "PEP695 type alias (3.12 syntax)" "$PYBIN" -c 'type X = int; v: X = 1; print("PEP 695 OK")'
    VENV_DIR="${TRIM_PKGTMP:-/tmp}/probe-venv"
    run "venv create test" sh -c "rm -rf '$VENV_DIR' && '$PYBIN' -m venv '$VENV_DIR' && '$VENV_DIR/bin/python' --version && echo VENV_OK"
else
    echo "python312 runtime NOT found at /var/apps/python312/target/bin" >> "$REPORT"
fi

section "11. NODE.JS RUNTIME"
NODEBIN=""
for n in /var/apps/nodejs_v22/target/bin/node /var/apps/nodejs_v22/target/bin/nodejs; do
    [ -x "$n" ] && NODEBIN="$n" && break
done
if [ -n "$NODEBIN" ]; then
    run "node version" "$NODEBIN" --version
    run "npm version" sh -c "$(dirname "$NODEBIN")/npm --version"
    run "node eval" "$NODEBIN" -e 'console.log("node eval OK", process.arch)'
else
    echo "nodejs_v22 runtime NOT found at /var/apps/nodejs_v22/target/bin" >> "$REPORT"
fi

section "12. YTDLP / OTHER TOOLS"
run "yt-dlp in PATH" sh -c 'command -v yt-dlp || echo NOT_IN_PATH'
run "curl" sh -c 'command -v curl && curl --version | head -1 || echo NO_CURL'
run "wget" sh -c 'command -v wget || echo NO_WGET'
run "tar/gzip" sh -c 'command -v tar gzip'

section "13. PACKAGE MANAGERS & TOOLCHAINS"

probe_tool() {
    # probe_tool <name> [args...] -- locate binary (PATH + runtime dirs) and run it
    local name="$1"; shift
    local bin
    bin=$(command -v "$name" 2>/dev/null)
    if [ -z "$bin" ]; then
        for d in /var/apps/*/target/bin /usr/local/bin /opt/bin "${HOME:-/root}/.local/bin"; do
            if [ -x "$d/$name" ]; then bin="$d/$name"; break; fi
        done
    fi
    if [ -n "$bin" ]; then
        run "$name -> $bin" "$bin" "$@"
    else
        {
            echo ""
            echo "--- $name"
            echo "NOT FOUND"
        } >> "$REPORT"
    fi
}

# --- APT / dpkg (Debian-based hosts)
run "apt family in PATH" sh -c 'command -v apt apt-get dpkg dpkg-deb 2>/dev/null; true'
probe_tool "apt" --version
probe_tool "apt-get" --version
probe_tool "dpkg" --version
run "dpkg architecture" sh -c 'command -v dpkg >/dev/null && dpkg --print-architecture || echo NO_DPKG'
runcap "apt sources" 15 sh -c 'cat /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | grep -vE "^\s*#|^\s*$" | head -10; echo "--- sources done"'
echo "NOTE: apt install/update require root; probe runs as $(whoami)" >> "$REPORT"

# --- pip / python package tooling
probe_tool "pip" --version
probe_tool "pip3" --version
probe_tool "pipx" --version
probe_tool "poetry" --version
probe_tool "conda" --version
run "system python3" sh -c 'command -v python3 && python3 --version || echo NO_SYSTEM_PYTHON3'
run "python3 -m pip" sh -c 'python3 -m pip --version 2>/dev/null || echo NO_PIP_MODULE'

# --- Node.js ecosystem
probe_tool "node" --version
probe_tool "npm" --version
probe_tool "npx" --version
probe_tool "pnpm" --version
probe_tool "yarn" --version
probe_tool "corepack" --version
run "npm global prefix" sh -c 'command -v npm >/dev/null && npm config get prefix 2>/dev/null || echo N/A'

# --- uv / uvx (Astral)
probe_tool "uv" --version
probe_tool "uvx" --version
run "uv python list (installed only)" sh -c 'command -v uv >/dev/null && uv python list --only-installed 2>/dev/null || echo N/A'

# --- Broad tool sweep
for t in git docker go cargo rustc java gcc g++ make cmake ninja jq 7z 7za \
         rsync aria2c sqlite3 openssl unzip zip xz bzip2 patch svn hg \
         tmux screen lsof strace tcpdump ip ifconfig ss; do
    run "which $t" sh -c "command -v $t || echo NOT_IN_PATH"
done

runcap "runtime bin contents" 80 sh -c 'for d in /var/apps/*/target/bin; do echo "== $d"; ls "$d" 2>/dev/null | head -20; done'

section "14. PERMISSIONS & STORAGE"
run "whoami" whoami
run "home dir" sh -c 'echo "TRIM_PKGHOME=$TRIM_PKGHOME"; ls -la "$TRIM_PKGHOME" 2>&1 | head -10'
run "var dir writable" sh -c 'touch "$TRIM_PKGVAR/.wtest" && echo WRITABLE && rm -f "$TRIM_PKGVAR/.wtest"'
run "tmp dir writable" sh -c 'touch "$TRIM_PKGTMP/.wtest" && echo WRITABLE && rm -f "$TRIM_PKGTMP/.wtest"'
run "data-share paths" sh -c 'echo "$TRIM_DATA_SHARE_PATHS" | tr ":" "\n"'
run "data-share writable" sh -c '
echo "$TRIM_DATA_SHARE_PATHS" | tr ":" "\n" | while read -r p; do
    [ -z "$p" ] && continue
    if touch "$p/.wtest" 2>/dev/null; then echo "$p : WRITABLE"; rm -f "$p/.wtest"
    else echo "$p : NOT writable"; fi
done'
run "network check (dns)" sh -c 'getent hosts github.com || echo DNS_FAIL'

section "15. DONE"
echo "probe completed at $(date '+%Y-%m-%d %H:%M:%S')" >> "$REPORT"

# Copy report to first data-share so user can retrieve it
if [ -n "$TRIM_DATA_SHARE_PATHS" ]; then
    FIRST_SHARE="${TRIM_DATA_SHARE_PATHS%%:*}"
    if [ -n "$FIRST_SHARE" ] && [ -d "$FIRST_SHARE" ]; then
        cp "$REPORT" "$FIRST_SHARE/probe-report.txt" 2>/dev/null \
            && echo "report copied to $FIRST_SHARE/probe-report.txt" >> "$REPORT"
    fi
fi

exit 0