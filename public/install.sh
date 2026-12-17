#!/bin/sh
set -eu

BASE_URL="${MAAZDB_BASE_URL:-https://maazdb.vercel.app}"
DEFAULT_VERSION="13.6.0"
RAW_VERSION="${1:-${MAAZDB_VERSION:-$DEFAULT_VERSION}}"
VERSION="${RAW_VERSION#v}"

if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    BLUE='\033[0;34m'
    YELLOW='\033[0;33m'
    NC='\033[0m'
else
    RED=''
    GREEN=''
    BLUE=''
    YELLOW=''
    NC=''
fi

say() { printf "%b\n" "$1"; }
die() { printf "%b\n" "${RED}Error: $1${NC}" >&2; exit 1; }

say "${BLUE}=== MaazDB Unix Installer (v${VERSION}) ===${NC}"

OS_TYPE="$(uname -s)"
ARCH_TYPE="$(uname -m)"

case "$OS_TYPE" in
    Linux)  PLATFORM="linux" ;;
    Darwin) PLATFORM="macos" ;;
    *)      die "Unsupported OS: $OS_TYPE (supported: Linux amd64, macOS arm64)" ;;
esac

case "$ARCH_TYPE" in
    x86_64|amd64)  ARCH="amd64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *)             die "Unsupported CPU architecture: $ARCH_TYPE" ;;
esac

if [ "$PLATFORM" = "linux" ] && [ "$ARCH" != "amd64" ]; then
    die "Prebuilt Linux server binaries target amd64. Standalone CLI source: https://github.com/42Wor/maazdb-cli"
fi

if [ "$PLATFORM" = "macos" ] && [ "$ARCH" != "arm64" ]; then
    die "Prebuilt macOS server binaries target Apple Silicon (arm64). Standalone CLI source: https://github.com/42Wor/maazdb-cli"
fi

if ! command -v tar >/dev/null 2>&1; then
    die "'tar' is required but not installed."
fi

if [ "$(id -u)" -eq 0 ]; then
    IS_ROOT=true
    INSTALL_DIR="/usr/local/bin"
    DATA_DIR="/var/lib/maazdb"
    ICON_DIR="/usr/share/pixmaps"
    APP_DIR="/usr/share/applications"
else
    IS_ROOT=false
    INSTALL_DIR="$HOME/.maazdb/bin"
    DATA_DIR="$HOME/.maazdb"
    ICON_DIR="$HOME/.local/share/pixmaps"
    APP_DIR="$HOME/.local/share/applications"
fi

TARGET="maazdb-${PLATFORM}-${ARCH}"
TAR_FILE="${TARGET}.tar.gz"
CHECKSUM_FILE="checksums-${PLATFORM}.txt"

DOWNLOAD_URL="${BASE_URL}/api/download/?tag=v${VERSION}&asset=${TAR_FILE}"
CHECKSUM_URL="${BASE_URL}/api/download/?tag=v${VERSION}&asset=${CHECKSUM_FILE}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM
ARCHIVE_PATH="$TMP_DIR/$TAR_FILE"
CHECKSUM_PATH="$TMP_DIR/$CHECKSUM_FILE"

download_file() {
    if command -v curl >/dev/null 2>&1; then
        curl -fSL --retry 3 --connect-timeout 15 "$1" -o "$2"
    elif command -v wget >/dev/null 2>&1; then
        wget -q -O "$2" "$1"
    else
        die "Either 'curl' or 'wget' is required to download MaazDB."
    fi
}

compute_sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}' | tr '[:upper:]' '[:lower:]'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}' | tr '[:upper:]' '[:lower:]'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$1" | awk '{print $NF}' | tr '[:upper:]' '[:lower:]'
    else
        printf ""
    fi
}

say "-> Downloading ${TAR_FILE} (v${VERSION})..."
if ! download_file "$DOWNLOAD_URL" "$ARCHIVE_PATH"; then
    die "Download failed ($DOWNLOAD_URL). Existing installation untouched."
fi

if [ "${MAAZDB_SKIP_VERIFY:-0}" != "1" ]; then
    say "-> Downloading ${CHECKSUM_FILE}..."
    if ! download_file "$CHECKSUM_URL" "$CHECKSUM_PATH"; then
        die "Checksum download failed ($CHECKSUM_URL). Pass MAAZDB_SKIP_VERIFY=1 only if intentionally bypassing verification."
    fi
    EXPECTED_HASH="$(awk -v f="$TAR_FILE" '$2 == f || $2 == ("*" f) || $2 == ("./" f) {print tolower($1); exit}' "$CHECKSUM_PATH")"
    if [ -z "$EXPECTED_HASH" ]; then
        die "Entry for ${TAR_FILE} not found in ${CHECKSUM_FILE}."
    fi
    ACTUAL_HASH="$(compute_sha256 "$ARCHIVE_PATH")"
    if [ -z "$ACTUAL_HASH" ]; then
        die "No SHA-256 tool found (sha256sum, shasum, or openssl required)."
    fi
    if [ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]; then
        die "SHA-256 mismatch for ${TAR_FILE}! Expected $EXPECTED_HASH, got $ACTUAL_HASH."
    fi
    say "${GREEN}-> SHA-256 verified.${NC}"
fi

tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"
if [ -d "$TMP_DIR/$TARGET" ]; then
    EXTRACTED_DIR="$TMP_DIR/$TARGET"
else
    EXTRACTED_DIR="$TMP_DIR"
fi

if [ ! -f "$EXTRACTED_DIR/maazdb-server" ] && [ ! -f "$EXTRACTED_DIR/maazdb-cli" ]; then
    die "Invalid archive layout: expected maazdb-server or maazdb-cli."
fi

say "-> Stopping active MaazDB processes..."
if [ "$PLATFORM" = "linux" ] && [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
    if [ "$IS_ROOT" = "true" ]; then
        systemctl stop maazdb.service 2>/dev/null || true
    else
        systemctl --user stop maazdb.service 2>/dev/null || true
    fi
elif [ "$PLATFORM" = "macos" ] && [ "$IS_ROOT" = "false" ] && command -v launchctl >/dev/null 2>&1; then
    launchctl bootout "gui/$(id -u)/com.maazdb.server" 2>/dev/null || true
fi

if command -v pkill >/dev/null 2>&1; then
    pkill -x maazdb-server 2>/dev/null || true
    pkill -x maazdb-cli 2>/dev/null || true
fi

mkdir -p "$INSTALL_DIR" "$DATA_DIR"

if [ -f "$EXTRACTED_DIR/maazdb-server" ]; then
    cp -f "$EXTRACTED_DIR/maazdb-server" "$INSTALL_DIR/maazdb-server"
    chmod 0755 "$INSTALL_DIR/maazdb-server"
fi

if [ -f "$EXTRACTED_DIR/maazdb-cli" ]; then
    cp -f "$EXTRACTED_DIR/maazdb-cli" "$INSTALL_DIR/maazdb-cli"
    chmod 0755 "$INSTALL_DIR/maazdb-cli"
fi

if [ "$PLATFORM" = "linux" ] && [ -f "$EXTRACTED_DIR/maazdb.ico" ]; then
    mkdir -p "$ICON_DIR" 2>/dev/null || true
    cp -f "$EXTRACTED_DIR/maazdb.ico" "$ICON_DIR/maazdb.ico" 2>/dev/null || true
fi

if [ "$PLATFORM" = "linux" ] && [ -f "$EXTRACTED_DIR/maazdb.desktop" ]; then
    if mkdir -p "$APP_DIR" 2>/dev/null; then
        sed -e "s|__EXEC__|$INSTALL_DIR/maazdb-cli|g" \
            -e "s|__ICON__|$ICON_DIR/maazdb.ico|g" \
            "$EXTRACTED_DIR/maazdb.desktop" > "$APP_DIR/maazdb.desktop" 2>/dev/null || true
        chmod 0755 "$APP_DIR/maazdb.desktop" 2>/dev/null || true
    fi
fi

if [ "$PLATFORM" = "linux" ] && [ -f "$INSTALL_DIR/maazdb-server" ] && [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
    if [ "$IS_ROOT" = "true" ]; then
        cat <<EOF > "/etc/systemd/system/maazdb.service"
[Unit]
Description=MaazDB High-Performance Server
After=network.target

[Service]
Type=simple
WorkingDirectory=$DATA_DIR
ExecStart=$INSTALL_DIR/maazdb-server
Restart=on-failure
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload || true
        systemctl enable maazdb.service >/dev/null 2>&1 || true
        systemctl start maazdb.service >/dev/null 2>&1 || true
    else
        USER_SERVICE_DIR="$HOME/.config/systemd/user"
        mkdir -p "$USER_SERVICE_DIR"
        cat <<EOF > "$USER_SERVICE_DIR/maazdb.service"
[Unit]
Description=MaazDB User Service
After=network.target

[Service]
Type=simple
WorkingDirectory=$DATA_DIR
ExecStart=$INSTALL_DIR/maazdb-server
Restart=on-failure

[Install]
WantedBy=default.target
EOF
        systemctl --user daemon-reload >/dev/null 2>&1 || true
        systemctl --user enable maazdb.service >/dev/null 2>&1 || true
        systemctl --user start maazdb.service >/dev/null 2>&1 || true
    fi
elif [ "$PLATFORM" = "macos" ] && [ "$IS_ROOT" = "false" ] && [ -f "$INSTALL_DIR/maazdb-server" ] && command -v launchctl >/dev/null 2>&1; then
    PLIST_DIR="$HOME/Library/LaunchAgents"
    PLIST_PATH="$PLIST_DIR/com.maazdb.server.plist"
    mkdir -p "$PLIST_DIR"
    cat <<EOF > "$PLIST_PATH"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.maazdb.server</string>
    <key>ProgramArguments</key>
    <array>
        <string>$INSTALL_DIR/maazdb-server</string>
    </array>
    <key>WorkingDirectory</key>
    <string>$DATA_DIR</string>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$DATA_DIR/maazdb-server.log</string>
    <key>StandardErrorPath</key>
    <string>$DATA_DIR/maazdb-server.err.log</string>
</dict>
</plist>
EOF
    launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH" >/dev/null 2>&1 || true
fi

if [ "$IS_ROOT" = "false" ]; then
    SHELL_NAME="$(basename "${SHELL:-sh}")"
    case "$SHELL_NAME" in
        zsh)  PROFILE_PATH="$HOME/.zshrc" ;;
        bash) PROFILE_PATH="$HOME/.bashrc" ;;
        fish) PROFILE_PATH="$HOME/.config/fish/config.fish" ;;
        *)    PROFILE_PATH="$HOME/.profile" ;;
    esac

    case ":$PATH:" in
        *":$INSTALL_DIR:"*) ;;
        *)
            if [ "$SHELL_NAME" = "fish" ]; then
                mkdir -p "$(dirname "$PROFILE_PATH")"
                if [ ! -f "$PROFILE_PATH" ] || ! grep -q "$INSTALL_DIR" "$PROFILE_PATH"; then
                    printf '\nfish_add_path "%s"\n' "$INSTALL_DIR" >> "$PROFILE_PATH"
                fi
            else
                if [ ! -f "$PROFILE_PATH" ] || ! grep -q "$INSTALL_DIR" "$PROFILE_PATH"; then
                    printf '\nexport PATH="%s:$PATH"\n' "$INSTALL_DIR" >> "$PROFILE_PATH"
                fi
            fi
            say "${YELLOW}-> Added $INSTALL_DIR to $PROFILE_PATH. Run: export PATH=\"$INSTALL_DIR:\$PATH\"${NC}"
            ;;
    esac
fi

say "${GREEN}MaazDB v${VERSION} installed to ${INSTALL_DIR}.${NC}"
say "Start server manually if no service manager ran: maazdb-server"
say "Connect CLI: maazdb-cli  (default admin password is 'admin' — change it right away)"