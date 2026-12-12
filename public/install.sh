#!/bin/sh
set -eu

REPO="42Wor/maazdb"
VERSION="${1:-13.6.0}"

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m'

printf "%b\n" "${BLUE}=== MaazDB Unix Installer (v${VERSION}) ===${NC}"

if [ "$(id -u)" -eq 0 ]; then
    IS_ROOT=true
    INSTALL_DIR="/usr/local/bin"
    ICON_DIR="/usr/share/pixmaps"
    APP_DIR="/usr/share/applications"
else
    IS_ROOT=false
    INSTALL_DIR="$HOME/.maazdb/bin"
    ICON_DIR="$HOME/.local/share/pixmaps"
    APP_DIR="$HOME/.local/share/applications"
fi

OS_TYPE="$(uname -s)"
ARCH_TYPE="$(uname -m)"

case "$OS_TYPE" in
    Linux) PLATFORM="linux" ;;
    Darwin) PLATFORM="macos" ;;
    *)
        printf "%b\n" "${RED}Error: Unsupported OS ($OS_TYPE)${NC}"
        exit 1
        ;;
esac

case "$ARCH_TYPE" in
    x86_64|amd64) ARCH="amd64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *) ARCH="amd64" ;;
esac

TARGET="maazdb-${PLATFORM}-${ARCH}"
TAR_FILE="${TARGET}.tar.gz"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

DOWNLOAD_URL="https://github.com/$REPO/releases/download/v$VERSION/$TAR_FILE"
printf "%b\n" "-> Downloading ${TAR_FILE} (v${VERSION})..."

if ! curl -fSL --retry 3 --connect-timeout 15 "$DOWNLOAD_URL" -o "$TMP_DIR/$TAR_FILE"; then
    printf "%b\n" "${RED}Error: Download failed ($DOWNLOAD_URL). Existing installation untouched.${NC}"
    exit 1
fi

tar -xzf "$TMP_DIR/$TAR_FILE" -C "$TMP_DIR"
EXTRACTED_FOLDER="$TMP_DIR/$TARGET"
if [ ! -d "$EXTRACTED_FOLDER" ]; then
    printf "%b\n" "${RED}Error: Invalid archive layout.${NC}"
    exit 1
fi

printf "%b\n" "-> Stopping active MaazDB processes..."
if [ "$PLATFORM" = "linux" ] && command -v systemctl >/dev/null 2>&1; then
    if [ "$IS_ROOT" = "true" ]; then
        systemctl stop maazdb.service 2>/dev/null || true
    else
        systemctl --user stop maazdb.service 2>/dev/null || true
    fi
fi
pkill -f maazdb-server 2>/dev/null || true
pkill -f maazdb-cli 2>/dev/null || true

mkdir -p "$INSTALL_DIR" "$ICON_DIR" "$APP_DIR"

if [ -f "$EXTRACTED_FOLDER/maazdb-server" ]; then
    cp -f "$EXTRACTED_FOLDER/maazdb-server" "$INSTALL_DIR/maazdb-server"
    chmod 0755 "$INSTALL_DIR/maazdb-server"
fi

if [ -f "$EXTRACTED_FOLDER/maazdb-cli" ]; then
    cp -f "$EXTRACTED_FOLDER/maazdb-cli" "$INSTALL_DIR/maazdb-cli"
    chmod 0755 "$INSTALL_DIR/maazdb-cli"
fi

if [ -f "$EXTRACTED_FOLDER/maazdb.ico" ]; then
    cp -f "$EXTRACTED_FOLDER/maazdb.ico" "$ICON_DIR/"
fi

if [ "$PLATFORM" = "linux" ] && [ -f "$EXTRACTED_FOLDER/maazdb.desktop" ]; then
    sed -e "s|__EXEC__|$INSTALL_DIR/maazdb-cli|g" \
        -e "s|__ICON__|$ICON_DIR/maazdb.ico|g" \
        "$EXTRACTED_FOLDER/maazdb.desktop" > "$APP_DIR/maazdb.desktop"
    chmod 0755 "$APP_DIR/maazdb.desktop"
fi

if [ "$PLATFORM" = "linux" ] && [ -f "$INSTALL_DIR/maazdb-server" ] && command -v systemctl >/dev/null 2>&1; then
    if [ "$IS_ROOT" = "true" ]; then
        cat <<EOF > "/etc/systemd/system/maazdb.service"
[Unit]
Description=MaazDB High-Performance Server
After=network.target

[Service]
Type=simple
ExecStart=$INSTALL_DIR/maazdb-server
Restart=on-failure
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload
        systemctl enable maazdb.service || true
        systemctl start maazdb.service || true
    else
        USER_SERVICE_DIR="$HOME/.config/systemd/user"
        mkdir -p "$USER_SERVICE_DIR"
        cat <<EOF > "$USER_SERVICE_DIR/maazdb.service"
[Unit]
Description=MaazDB User Service
After=network.target

[Service]
Type=simple
ExecStart=$INSTALL_DIR/maazdb-server
Restart=on-failure

[Install]
WantedBy=default.target
EOF
        systemctl --user daemon-reload
        systemctl --user enable maazdb.service || true
        systemctl --user start maazdb.service || true
    fi
fi

SHELL_NAME="$(basename "${SHELL:-sh}")"
case "$SHELL_NAME" in
    zsh) PROFILE_PATH="$HOME/.zshrc" ;;
    bash) PROFILE_PATH="$HOME/.bashrc" ;;
    *) PROFILE_PATH="$HOME/.profile" ;;
esac

if [ "$IS_ROOT" = "false" ] && [ -f "$PROFILE_PATH" ]; then
    if ! grep -q "$INSTALL_DIR" "$PROFILE_PATH"; then
        printf '\nexport PATH="$PATH:%s"\n' "$INSTALL_DIR" >> "$PROFILE_PATH"
        printf "%b\n" "${YELLOW}Reload shell or run: source $PROFILE_PATH${NC}"
    fi
fi

printf "%b\n" "${GREEN}MaazDB v${VERSION} installed. Run: maazdb-cli${NC}"