#!/usr/bin/env bash
# Terrarium install script for a fresh Ubuntu 24.04 LTS server. Run once, as root:
#
#   curl -fsSL <url of this file> -o install.sh && sudo bash install.sh
#
# What it does:
#   1. Checks the OS and that the server is fresh.
#   2. Updates the system and installs nginx, git, sqlite3, ufw, nftables and unattended-upgrades.
#   3. Firewall: only SSH, 80 and 443.
#   4. Creates the users and folders.
#   5. Gives Terrarium read access to its source (a deploy key, with a guide), then fetches and builds the
#      newest release on this server.
#   6. Installs the systemd units for the web app and the agent.
#   7. Temporary access for the setup wizard: HTTPS on the server's IP with a self-signed certificate, and a
#      one-time setup code printed at the end.
#
# Running it again on an installed server rebuilds and reinstalls Terrarium; users and settings are kept.
#
# Options:
#   --repo <ssh url>     Source repository (default: the official one)
#   --ref <tag>          Which signed release to install (default: the newest vX.Y.Z tag)
#   --source <dir>       Development: build from a local folder instead of the repository (it is only read)
#   --yes                Do not ask questions; fail instead
#   --skip-upgrade       Do not run apt upgrade (development)
#   --no-firewall        Do not touch the firewall (development)
#   --update             Update an installed Terrarium to --ref without questions (used by terrarium-update.service)
set -Eeuo pipefail

REPO_URL="git@github.com:lizzard85/Terrarium.git"
REF=""
SOURCE_DIR=""
ASSUME_YES=0
SKIP_UPGRADE=0
UPDATE=0
NO_FIREWALL=0

# GitHub's published SSH host key (https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints),
# pinned so the first connection cannot be intercepted.
GITHUB_HOST_KEY="github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"

# The public half of the key Terrarium's releases are signed with. Only tags signed with it are built.
RELEASE_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBG9lFDkw+9QQZlZriw4c+3myTSGPcUK2PIVhGkcrcSX"

ROOT=/opt/terrarium
TOOLS=$ROOT/tools
RELEASES=$ROOT/releases
REPO_DIR=$ROOT/repo.git
ETC=/etc/terrarium
DATA=/var/lib/terrarium
BUILD_HOME=/var/cache/terrarium-build
WORK=$BUILD_HOME/work
KEEP_RELEASES=3
LOG=/var/log/terrarium-install.log
BUILD_LOG=/var/log/terrarium-build.log

while [ $# -gt 0 ]; do
    case "$1" in
        --repo) REPO_URL="$2"; shift 2 ;;
        --ref) REF="$2"; shift 2 ;;
        --source) SOURCE_DIR="$2"; shift 2 ;;
        --yes) ASSUME_YES=1; shift ;;
        --skip-upgrade) SKIP_UPGRADE=1; shift ;;
        --no-firewall) NO_FIREWALL=1; shift ;;
        --update) UPDATE=1; ASSUME_YES=1; SKIP_UPGRADE=1; shift ;;
        -h|--help) sed -n '2,/^set -Eeuo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
done

# ---------------------------------------------------------------------------------------------------------------
# Helpers

if [ -t 1 ]; then BOLD=$'\e[1m'; DIM=$'\e[2m'; BLUE=$'\e[34m'; GREEN=$'\e[32m'; YELLOW=$'\e[33m'; RED=$'\e[31m'; RESET=$'\e[0m'
else BOLD=""; DIM=""; BLUE=""; GREEN=""; YELLOW=""; RED=""; RESET=""; fi

step() { echo; echo "${BLUE}${BOLD}→ $*${RESET}"; }
info() { echo "  $*"; }
ok()   { echo "  ${GREEN}✓${RESET} $*"; }
warn() { echo "  ${YELLOW}!${RESET} $*"; }
fail() { echo; echo "${RED}${BOLD}✗ $*${RESET}" >&2; echo "  The full log is in $LOG" >&2; exit 1; }

confirm() {
    # confirm "question" → returns 0 on yes. With --yes there is nobody to ask, so the answer is no.
    if [ "$ASSUME_YES" -eq 1 ]; then return 1; fi
    local answer
    read -r -p "  $1 [y/N] " answer </dev/tty
    [[ "$answer" =~ ^[Yy]$ ]]
}

# Deletes a folder only if it is one of the exact folders this script owns. A typo or an empty variable can
# therefore never delete anything else.
remove_owned_dir() {
    local target="$1"
    case "$target" in
        "$WORK"|"$RELEASES"/*) ;;
        *) fail "Refusing to delete '$target': not a folder this script manages." ;;
    esac
    [ -n "$target" ] && [ "$target" != "/" ] || fail "Refusing to delete an empty path."
    if [ "$target" = "$(readlink -f "$ROOT/current" 2>/dev/null || true)" ]; then
        fail "Refusing to delete the release that is running: $target"
    fi
    rm -rf --one-file-system -- "$target"
}

# DOTNET_TieredPGO=0: the compiler and MSBuild run for a short time, and measuring themselves to get faster later only
# slows them down (the agent compiles in half the time). It changes how the build tools run, not what they make.
as_builder() {
    runuser -u terrarium-build -- env -i \
        HOME="$BUILD_HOME" \
        PATH="$TOOLS/dotnet:$TOOLS/node/bin:/usr/local/bin:/usr/bin:/bin" \
        DOTNET_ROOT="$TOOLS/dotnet" \
        DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1 \
        DOTNET_TieredPGO=0 \
        NUGET_PACKAGES="$BUILD_HOME/nuget" \
        "$@"
}

# apt-get, but waits while something else is using it: a new server installs updates by itself right after its first
# boot. Nothing has been changed yet when apt reports a lock, so trying again is safe.
apt_get() {
    local errors waited=0 code
    errors=$(mktemp)
    while true; do
        code=0
        apt-get -o DPkg::Lock::Timeout=60 "$@" 2>"$errors" || code=$?
        if [ "$code" -ne 0 ] && [ "$waited" -lt 1200 ] && grep -qE "Could not get lock|Unable to (acquire|lock)" "$errors"; then
            [ "$waited" -gt 0 ] || info "The server is busy installing updates by itself. Waiting for it to finish (up to 20 minutes)…"
            sleep 5
            waited=$((waited + 5))
            continue
        fi
        cat "$errors" >&2
        rm -f "$errors"
        return "$code"
    done
}

# The web interface is built with npm packages from many people, so it is shut in: it can write its own
# folder, what it makes and npm's downloads, and nothing it starts lives on. The source of the web app and the agent,
# which root runs later, is out of its reach. No package may run a script when it is installed; none of them needs to.
as_web_builder() {
    systemctl stop terrarium-build-web.service 2>/dev/null || true # left by an update that was stopped
    systemd-run --quiet --wait --pipe --collect --expand-environment=no --service-type=exec --unit=terrarium-build-web \
        --uid=terrarium-build --gid=terrarium-build --working-directory="$WORK/web" \
        --property=RuntimeMaxSec=20min --property=CPUWeight=20 --property=IOWeight=20 --property=OOMScoreAdjust=500 \
        --property=ProtectSystem=strict --property="ReadWritePaths=$WORK/web $WWWROOT $BUILD_HOME/npm" \
        --property=ProtectHome=yes --property=PrivateTmp=yes --property=PrivateDevices=yes --property=PrivateIPC=yes \
        --property=ProtectKernelTunables=yes --property=ProtectKernelModules=yes --property=ProtectControlGroups=yes \
        --property=NoNewPrivileges=yes --property=RestrictSUIDSGID=yes --property=CapabilityBoundingSet= \
        -- /usr/bin/env -i HOME="$BUILD_HOME/npm" PATH="$TOOLS/node/bin:/usr/bin:/bin" \
        npm_config_cache="$BUILD_HOME/npm" npm_config_update_notifier=false npm_config_fund=false npm_config_audit=false \
        "$@"
}

# The folder goes into the web app's project, so there may only be files for a browser in it: no code, and no links.
web_interface_is_clean() {
    local odd
    odd=$(find "$WWWROOT" ! -type d ! \( -type f -regextype posix-extended -regex '.*\.(html|js|css|svg|png|ico|woff2?)' \) -print -quit)
    [ -z "$odd" ] || { echo "Unexpected file in the web interface: $odd"; return 1; }
    [ -f "$WWWROOT/index.html" ] || { echo "The web interface has no index.html."; return 1; }
}

end_build_processes() { pkill -KILL -u terrarium-build 2>/dev/null || true; }

# 75 → "1:15"
minutes() { printf '%d:%02d' $(($1 / 60)) $(($1 % 60)); }

# Runs a build step; its output goes to the build log, and on failure the end of it is shown. Says how long it took,
# so a slow server shows where the time goes.
build_step() {
    local name="$1"; shift
    local started=$SECONDS
    info "$name…"
    echo "=== $name $(date -Is)" >>"$BUILD_LOG"
    if ! "$@" >>"$BUILD_LOG" 2>&1; then
        echo
        tail -n 25 "$BUILD_LOG" | sed 's/^/    /'
        fail "Building the $name failed. The lines above say why; everything is in $BUILD_LOG. Nothing was changed on the running Terrarium."
    fi
    echo "  ${DIM}$name: $(minutes $((SECONDS - started)))${RESET}"
}

git_ssh() {
    GIT_SSH_COMMAND="ssh -i $ETC/deploy-key -o IdentitiesOnly=yes -o UserKnownHostsFile=$ETC/known_hosts -o StrictHostKeyChecking=yes" "$@"
}

# A service that fails to start makes systemctl return an error; that must not stop the script, because the
# health check below decides what happens next (going back to the previous release).
start_services() {
    systemctl reset-failed terrarium-agent.service terrarium-web.service 2>/dev/null || true
    systemctl restart terrarium-agent.service terrarium-web.service 2>/dev/null || true
}

wait_healthy() {
    local i
    for i in $(seq 1 60); do
        if curl -fsS -o /dev/null http://127.0.0.1:5100/api/health 2>/dev/null; then return 0; fi
        # Give up early when systemd has given up restarting it.
        if [ "$i" -gt 10 ] && systemctl is-failed --quiet terrarium-web.service; then return 1; fi
        sleep 1
    done
    return 1
}

# ---------------------------------------------------------------------------------------------------------------
# 1. Checks

[ "$(id -u)" -eq 0 ] || { echo "Run this as root: sudo bash $0" >&2; exit 1; }

mkdir -p "$(dirname "$LOG")"
# The setup code is shown at the end, so only root may read the log. Also a log made by an older version.
touch "$LOG"
chmod 0600 "$LOG"
exec > >(tee -a "$LOG") 2>&1
trap 'fail "Unexpected error on line $LINENO (exit code $?)."' ERR
echo "=== Terrarium install $(date -Is) ===" >>"$LOG"

echo "${BOLD}Terrarium installer${RESET}"

step "Checking the server"
# shellcheck disable=SC1091
. /etc/os-release
[ "${ID:-}" = "ubuntu" ] && [ "${VERSION_ID:-}" = "24.04" ] || fail "Terrarium needs Ubuntu 24.04 LTS. This is ${PRETTY_NAME:-unknown}."
[ "$(uname -m)" = "x86_64" ] || fail "Terrarium needs a 64-bit Intel/AMD server (x86_64). This is $(uname -m)."
pidof systemd >/dev/null || [ -d /run/systemd/system ] || fail "systemd is not running."
ok "$PRETTY_NAME, $(uname -m)"

if [ -n "$SOURCE_DIR" ]; then
    SOURCE_DIR="$(cd "$SOURCE_DIR" && pwd)"
    [ -f "$SOURCE_DIR/Terrarium.slnx" ] || fail "--source $SOURCE_DIR does not look like the Terrarium source."
    warn "Development install from $SOURCE_DIR (only read, never written)"
fi

# Programs started as another user inherit the current folder. Started from /root, which the build user may not read,
# dotnet stops without saying why.
cd /

if [ -L "$ROOT/current" ]; then
    ok "Terrarium is installed already ($(basename "$(readlink -f "$ROOT/current")")). It will be rebuilt; users and settings are kept."
else
    # A server that already serves sites is not fresh: our nginx setup would take over ports 80 and 443.
    others=$( (find /etc/nginx/sites-enabled -mindepth 1 -maxdepth 1 ! -name default ! -name terrarium 2>/dev/null || true) | wc -l)
    if [ "$others" -gt 0 ]; then
        warn "nginx already has $others site(s) enabled. Terrarium expects a fresh server and takes over ports 80 and 443."
        confirm "Continue anyway?" || fail "Stopped. Use a fresh Ubuntu 24.04 server."
    fi
    ok "Fresh server"
fi

# ---------------------------------------------------------------------------------------------------------------
# 2. Packages

step "Installing system packages"
export DEBIAN_FRONTEND=noninteractive
# clang and zlib: the agent is compiled to native code. xz-utils: the Node.js download.
# nftables: the agent closes the projects' ports to each other with it.
PACKAGES=(nginx git sqlite3 python3 ufw nftables unattended-upgrades openssl curl ca-certificates rsync clang zlib1g-dev xz-utils)
# An update with every package there already leaves apt alone: refreshing its lists takes a while on a small server,
# and unattended-upgrades keeps the packages up to date every day anyway.
if [ "$UPDATE" -eq 1 ] && [ "$(dpkg-query -W -f='${db:Status-Abbrev}\n' "${PACKAGES[@]}" 2>/dev/null | grep -c '^ii')" -eq "${#PACKAGES[@]}" ]; then
    ok "All packages are installed"
else
    apt_get update -qq
    if [ "$SKIP_UPGRADE" -eq 0 ]; then
        info "Updating the system (can take a few minutes)…"
        apt_get -y -qq -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold upgrade >/dev/null
    fi
    apt_get install -y -qq --no-install-recommends "${PACKAGES[@]}" >/dev/null
fi
ok "nginx $(nginx -v 2>&1 | sed 's/.*\///'), git $(git --version | awk '{print $3}')"

# Security updates install themselves.
cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
ok "Automatic security updates on"

# ---------------------------------------------------------------------------------------------------------------
# 3. Firewall

step "Firewall"
if [ "$NO_FIREWALL" -eq 1 ]; then
    warn "Skipped (--no-firewall)"
else
    ssh_port=$(sshd -T 2>/dev/null | awk '/^port /{print $2; exit}' || true)
    ssh_port=${ssh_port:-22}
    # SSH first, so enabling the firewall can never lock you out.
    ufw allow "$ssh_port/tcp" comment 'SSH' >/dev/null
    ufw allow 80/tcp comment 'HTTP' >/dev/null
    ufw allow 443/tcp comment 'HTTPS' >/dev/null
    ufw --force enable >/dev/null
    ok "Open: SSH ($ssh_port), 80, 443. Everything else is closed."
fi

# ---------------------------------------------------------------------------------------------------------------
# 4. Users and folders

step "Users and folders"
# terrarium: runs the web app, may talk to the agent's socket. terrarium-build: builds Terrarium, owns nothing else.
id terrarium >/dev/null 2>&1 || useradd --system --home-dir "$DATA" --no-create-home --shell /usr/sbin/nologin terrarium
id terrarium-build >/dev/null 2>&1 || useradd --system --home-dir "$BUILD_HOME" --no-create-home --shell /usr/sbin/nologin terrarium-build
install -d -m 0755 -o root -g root "$ROOT" "$TOOLS" "$RELEASES"
install -d -m 0700 -o root -g root "$ETC"
install -d -m 0700 -o terrarium-build -g terrarium-build "$BUILD_HOME"
ok "Users terrarium and terrarium-build, folders under $ROOT"

# ---------------------------------------------------------------------------------------------------------------
# 5a. Source

rm_work() { [ -d "$WORK" ] && remove_owned_dir "$WORK"; return 0; }

if [ -n "$SOURCE_DIR" ]; then
    step "Copying the local source"
    rm_work
    install -d -m 0755 -o terrarium-build -g terrarium-build "$WORK"
    rsync -a --exclude bin/ --exclude obj/ --exclude node_modules/ --exclude .git/ --exclude .data/ --exclude /tmp/ \
        --exclude 'src/Terrarium.Web/wwwroot/' "$SOURCE_DIR/" "$WORK/"
    chown -R terrarium-build:terrarium-build "$WORK"
    # safe.directory: the folder belongs to another user (e.g. the Windows side in WSL); this is a read-only call.
    COMMIT=$(git -c safe.directory="$SOURCE_DIR" -C "$SOURCE_DIR" rev-parse HEAD 2>/dev/null || echo local)
    RELEASE_NAME="dev-$(date +%Y%m%d-%H%M%S)"
    VERSION_ARGS=()
    ok "Copied to $WORK"
else
    if [ "$UPDATE" -eq 1 ]; then
        [ -d "$REPO_DIR" ] || fail "This Terrarium was installed from a local folder, so it cannot update itself. Run the install script instead."
        [ -n "$REF" ] || fail "--update needs --ref."
        REPO_URL=$(git -C "$REPO_DIR" config --get remote.origin.url)
    fi

    step "Access to the source code"
    if [ ! -f "$ETC/deploy-key" ]; then
        ssh-keygen -q -t ed25519 -N "" -C "terrarium@$(hostname)" -f "$ETC/deploy-key"
    fi
    chmod 0600 "$ETC/deploy-key"
    echo "$GITHUB_HOST_KEY" >"$ETC/known_hosts"

    if git_ssh git ls-remote "$REPO_URL" HEAD >/dev/null 2>&1; then
        ok "Terrarium can read $REPO_URL"
    else
        # git@github.com:owner/name.git → owner/name
        slug=$(echo "$REPO_URL" | sed -E 's#^(git@github\.com:|ssh://git@github\.com/)##; s#\.git$##')
        echo
        echo "  Terrarium needs read access to its source code. Add this server's key to the repository:"
        echo
        echo "  1. Open ${BOLD}https://github.com/$slug/settings/keys/new${RESET}"
        echo "  2. Title:  ${BOLD}terrarium · $(hostname)${RESET}"
        echo "  3. Key:"
        echo
        echo "     ${BOLD}$(cat "$ETC/deploy-key.pub")${RESET}"
        echo
        echo "  4. Leave ${BOLD}Allow write access${RESET} unchecked. Terrarium only reads, so a leaked key can never change the code."
        echo "  5. Click ${BOLD}Add key${RESET}."
        echo
        [ "$ASSUME_YES" -eq 0 ] || fail "No access to $REPO_URL, and --yes means there is nobody to add the key."
        while true; do
            read -r -p "  Press Enter when the key is added (or type q to stop) " answer </dev/tty
            [ "$answer" = "q" ] && fail "Stopped. Run the script again when the key is added; the key is kept."
            if output=$(git_ssh git ls-remote "$REPO_URL" HEAD 2>&1); then
                ok "Access works"
                break
            fi
            warn "No access yet: $(echo "$output" | tail -1)"
            info "Check that the key was added to $slug, then try again."
        done
    fi

    step "Fetching the source"
    if [ -d "$REPO_DIR" ]; then
        git_ssh git -C "$REPO_DIR" fetch --quiet --prune --tags origin '+refs/heads/*:refs/heads/*'
    else
        git_ssh git clone --quiet --bare "$REPO_URL" "$REPO_DIR"
    fi

    if [ -z "$REF" ]; then
        REF=$(git -C "$REPO_DIR" tag -l 'v[0-9]*' --sort=-v:refname | head -1)
        [ -n "$REF" ] || fail "The repository has no release tags (vX.Y.Z) yet."
    fi
    # Resolved once, so the object that is verified is also the one that is built.
    TAG_OBJECT=$(git -C "$REPO_DIR" rev-parse --verify --quiet "refs/tags/$REF") || fail "'$REF' is not a release tag in the repository."

    # Only releases signed with Terrarium's release key are built: access to the repository alone is not enough to
    # put code on this server.
    echo "release@terrarium namespaces=\"git\" $RELEASE_KEY" >"$ETC/allowed_signers"
    chmod 0644 "$ETC/allowed_signers"
    if ! git -C "$REPO_DIR" -c gpg.format=ssh -c gpg.ssh.allowedSignersFile="$ETC/allowed_signers" verify-tag "$TAG_OBJECT" >/dev/null 2>&1; then
        fail "'$REF' is not signed with Terrarium's release key. Nothing was installed."
    fi
    # The signature covers the name inside the tag, not the name it is published under. Without this check an old
    # signed release could be published again as a newer version.
    signed_name=$(git -C "$REPO_DIR" cat-file tag "$TAG_OBJECT" | sed -n '/^$/q; s/^tag //p')
    [ "$signed_name" = "$REF" ] || fail "'$REF' was signed as '$signed_name'. Nothing was installed."
    COMMIT=$(git -C "$REPO_DIR" rev-parse --verify --quiet "$TAG_OBJECT^{commit}") || fail "'$REF' does not point to a commit."
    ok "Signature of $REF verified"

    rm_work
    install -d -m 0755 -o terrarium-build -g terrarium-build "$WORK"
    git -C "$REPO_DIR" archive "$COMMIT" | runuser -u terrarium-build -- tar -x -C "$WORK"
    RELEASE_NAME="$(echo "$REF" | tr -c 'A-Za-z0-9._-' '-' | sed 's/-*$//')-$(date +%Y%m%d-%H%M%S)"
    VERSION_ARGS=()
    if [[ "$REF" =~ ^v([0-9]+\.[0-9]+\.[0-9]+.*)$ ]]; then
        VERSION_ARGS=("-p:Version=${BASH_REMATCH[1]}")
    fi
    ok "$REF (${COMMIT:0:7})"
fi

# ---------------------------------------------------------------------------------------------------------------
# 5b. Build tools, kept under /opt/terrarium/tools so the system's own packages are not touched. The script that gets
# them also runs every night. It is taken from the verified commit, not from the build user's folder.

step "Build tools"
DOWNLOADS=$(mktemp -d /root/terrarium-download.XXXXXX)
if [ -n "$SOURCE_DIR" ]; then
    cp "$SOURCE_DIR/install/systemd/update-tools.py" "$DOWNLOADS/"
else
    git -C "$REPO_DIR" show "$COMMIT:install/systemd/update-tools.py" >"$DOWNLOADS/update-tools.py"
fi
/usr/bin/python3 -I "$DOWNLOADS/update-tools.py" || fail "The build tools could not be installed. The lines above say why."
rm -rf -- "$DOWNLOADS"
ok ".NET SDK $(cd / && "$TOOLS/dotnet/dotnet" --version)"
ok "Node.js $("$TOOLS/node/bin/node" --version)"

# ---------------------------------------------------------------------------------------------------------------
# 5c. Build, as the unprivileged build user

step "Building Terrarium (a few minutes)"
OUT="$WORK/out"
WWWROOT="$WORK/src/Terrarium.Web/wwwroot"
BUILD_ARGS=(-c Release -r linux-x64 -v q --nologo "-p:SourceRevisionId=$COMMIT" "${VERSION_ARGS[@]}")
: >"$BUILD_LOG"
build_started=$SECONDS
# The web interface goes into the web app, so it is built first.
end_build_processes
install -d -m 0755 -o terrarium-build -g terrarium-build "$WWWROOT" "$BUILD_HOME/npm"
build_step "web interface" as_web_builder bash -c "npm ci --ignore-scripts && npm run build"
build_step "check of the web interface" web_interface_is_clean
# Both programs are compiled first, while the compiler is warmed up. Then the build servers stop and the native code
# of the agent is made: that needs most memory (over 1 GB), and the servers would keep another 0.5 to 1 GB.
# Everything is built in this run's fresh folder, from the verified source only.
build_step "agent" as_builder dotnet build "$WORK/src/Terrarium.Agent" "${BUILD_ARGS[@]}"
build_step "web app" as_builder dotnet build "$WORK/src/Terrarium.Web" "${BUILD_ARGS[@]}" --self-contained
as_builder dotnet build-server shutdown >>"$BUILD_LOG" 2>&1 || true
build_step "web app files" as_builder dotnet publish "$WORK/src/Terrarium.Web" "${BUILD_ARGS[@]}" --self-contained \
    --no-build --disable-build-servers -m:1 -o "$OUT/web"
build_step "agent native code" as_builder dotnet publish "$WORK/src/Terrarium.Agent" "${BUILD_ARGS[@]}" \
    --no-build --disable-build-servers -m:1 -o "$OUT/agent"
[ -x "$OUT/agent/terrarium-agent" ] && [ -x "$OUT/web/terrarium-web" ] || fail "The build did not produce the programs."
ok "Built in $(minutes $((SECONDS - build_started)))"

# The release is owned by root and read-only for everyone else: the web app can never change its own code.
RELEASE="$RELEASES/$RELEASE_NAME"
install -d -m 0755 -o root -g root "$RELEASE"
end_build_processes # nothing may change the programs while they are copied
cp -a "$OUT/agent" "$OUT/web" "$RELEASE/"
# What root runs as it is, the units and the next install script, never goes through the build user's folder.
if [ -n "$SOURCE_DIR" ]; then
    install -d -m 0755 "$RELEASE/install"
    cp -r "$SOURCE_DIR/install/systemd" "$SOURCE_DIR/install/install.sh" "$RELEASE/install/"
else
    git -C "$REPO_DIR" archive "$COMMIT" install/systemd install/install.sh | tar -x -C "$RELEASE" --no-same-owner
fi
chown -R root:root "$RELEASE"
chmod -R go-w "$RELEASE"
printf '%s\n%s\n' "${REF:-dev}" "$COMMIT" >"$RELEASE/RELEASE"
rm_work
ok "Release $RELEASE_NAME"

# ---------------------------------------------------------------------------------------------------------------
# 6. Services

step "Starting Terrarium"
PREVIOUS=$(readlink -f "$ROOT/current" 2>/dev/null || true)
ln -sfn "$RELEASE" "$ROOT/current.new" && mv -Tf "$ROOT/current.new" "$ROOT/current"

install -m 0644 "$RELEASE"/install/systemd/terrarium-* /etc/systemd/system/
# "sudo terrarium", for what has to work without the browser. Never over a program someone else put there.
if [ -L /usr/local/bin/terrarium ] || [ ! -e /usr/local/bin/terrarium ]; then
    ln -sfn "$ROOT/current/install/systemd/terrarium.sh" /usr/local/bin/terrarium
fi
systemctl daemon-reload
systemctl enable --now terrarium-agent.socket >/dev/null 2>&1
systemctl enable terrarium-web.socket terrarium-web.service >/dev/null 2>&1
start_services

if ! wait_healthy; then
    journalctl -u terrarium-web -u terrarium-agent -n 30 --no-pager -o cat 2>/dev/null | sed 's/^/    /' || true
    if [ -n "$PREVIOUS" ] && [ -d "$PREVIOUS" ]; then
        warn "The new version did not start. Going back to $(basename "$PREVIOUS")."
        ln -sfn "$PREVIOUS" "$ROOT/current.new" && mv -Tf "$ROOT/current.new" "$ROOT/current"
        if [ -d "$PREVIOUS/install/systemd" ]; then
            install -m 0644 "$PREVIOUS"/install/systemd/terrarium-* /etc/systemd/system/
            if [ ! -f "$PREVIOUS/install/systemd/terrarium-web.socket" ]; then
                systemctl disable --now terrarium-web.socket >/dev/null 2>&1 || true
                rm -f /etc/systemd/system/terrarium-web.socket
            fi
            systemctl daemon-reload
        fi
        start_services
        # The failed release goes, so it can never push a working one out of the kept releases.
        remove_owned_dir "$RELEASE"
        if wait_healthy; then
            fail "The new version did not start; $(basename "$PREVIOUS") is running again. The log lines above say why."
        fi
        fail "The new version did not start, and going back to $(basename "$PREVIOUS") did not work either. Check: journalctl -u terrarium-web"
    fi
    fail "Terrarium did not start. The log lines above say why."
fi
ok "Web app and agent are running"

# Keep the newest few releases for rollback; never the running one.
mapfile -t old < <(ls -1dt "$RELEASES"/*/ 2>/dev/null | sed 's#/$##' | tail -n +$((KEEP_RELEASES + 1)))
for dir in "${old[@]}"; do
    [ "$dir" = "$(readlink -f "$ROOT/current")" ] && continue
    remove_owned_dir "$dir"
done

# ---------------------------------------------------------------------------------------------------------------
# 7. Temporary HTTPS access on the server's IP

step "Temporary HTTPS access"
install -d -m 0700 "$ETC/tls"
if [ ! -f "$ETC/tls/setup.crt" ]; then
    san="DNS:$(hostname)"
    for ip in $(hostname -I); do san="$san,IP:$ip"; done
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 825 \
        -subj "/CN=Terrarium setup ($(hostname))" -addext "subjectAltName=$san" \
        -keyout "$ETC/tls/setup.key" -out "$ETC/tls/setup.crt" 2>/dev/null
    chmod 0600 "$ETC/tls/setup.key"
fi

# The agent writes Terrarium's nginx configuration (one template, kept in the agent), tests it with nginx -t and
# reloads nginx. Re-running the installer therefore keeps an address set up later in the browser.
systemctl enable nginx >/dev/null 2>&1
systemctl start nginx
if ! answer=$(curl -sS --fail-with-body --unix-socket /run/terrarium/agent.sock -X POST http://terrarium-agent/v1/panel/apply 2>&1); then
    fail "The agent could not write the nginx configuration: $answer"
fi
ok "nginx is configured by the agent"

# ---------------------------------------------------------------------------------------------------------------
# Done

ip=$(hostname -I | awk '{print $1}')
fingerprint=$(openssl x509 -in "$ETC/tls/setup.crt" -noout -fingerprint -sha256 | cut -d= -f2)
version=$(head -1 "$RELEASE/RELEASE")

echo
if [ "$UPDATE" -eq 1 ]; then
    echo "${GREEN}${BOLD}Terrarium is updated to $version${RESET} ${DIM}(${COMMIT:0:7}, in $(minutes "$SECONDS"))${RESET}"
    exit 0
fi
echo "${GREEN}${BOLD}Terrarium is installed${RESET} ${DIM}($version, ${COMMIT:0:7})${RESET}"
echo
if [ -f "$DATA/setup-code" ]; then
    echo "  Open ${BOLD}https://$ip/${RESET} in your browser to finish the setup."
    echo
    echo "  The browser warns about the certificate: it is made by this server, not by a certificate authority."
    echo "  Check that the browser shows this SHA-256 fingerprint, then continue:"
    echo "  ${DIM}$fingerprint${RESET}"
    echo
    echo "  Setup code:  ${BOLD}$(cat "$DATA/setup-code")${RESET}"
    echo "  ${DIM}(show it again with: sudo cat $DATA/setup-code)${RESET}"
else
    echo "  Open ${BOLD}https://$ip/${RESET} and log in."
fi
echo
