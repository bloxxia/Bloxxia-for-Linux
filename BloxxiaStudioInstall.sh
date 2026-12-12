#!/bin/bash
# Copyright (c) 2026 Torpehdo
# Licensed under the BSD 3-Clause License. See LICENSE file in the project root. https://github.com/Bloxxia/Bloxxia-for-Linux

set -e

if ! command -v 7z >/dev/null 2>&1; then
    echo "Error: '7z' (p7zip-full) is required to extract 2021Studio.7z."
    exit 1
fi

export WINEPREFIX="$HOME/.bloxxiawine"
export WINEARCH="win64"
export WINEDLLOVERRIDES="mscoree,mshtml="

if [ ! -d "$HOME/.bloxxiawine" ]; then
    echo "Creating isolated Wine prefix at $HOME/.bloxxiawine..."
    wineboot --init
    wineserver -w

    echo "Removing host filesystem access..."
    rm -f "$HOME/.bloxxiawine/dosdevices/z:"

    for dir in "Desktop" "Documents" "Downloads" "Music" "Pictures" "Videos" "Templates"; do
        TARGET_DIR="$HOME/.bloxxiawine/drive_c/users/$USER/$dir"
        if [ -L "$TARGET_DIR" ]; then
            rm -f "$TARGET_DIR"
        fi
        mkdir -p "$TARGET_DIR"
    done

        echo ""
echo "=========================================="
echo "Select Graphics Renderer:"
echo "1) Vulkan (DXVK) - Recommended for modern GPUs"
echo "2) OpenGL (WineD3D) - Recommended for older GPUs (e.g. Intel HD 2000/3000/4000)"
echo "=========================================="
read -p "Enter choice [1 or 2] (default: 1): " RENDERER_CHOICE < /dev/tty
RENDERER_CHOICE=${RENDERER_CHOICE:-1}

if [ "$RENDERER_CHOICE" = "2" ]; then
    echo "Configuring OpenGL (WineD3D) renderer..."
    wine reg add "HKEY_CURRENT_USER\Software\Wine\Direct3D" /v "renderer" /t REG_SZ /d "gl" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "d3d9" /t REG_SZ /d "builtin" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "d3d10core" /t REG_SZ /d "" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "d3d11" /t REG_SZ /d "" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "dxgi" /t REG_SZ /d "" /f
else
    echo "Downloading and installing DXVK (Vulkan)..."
    TMP_DXVK=$(mktemp -d /tmp/bloxxia-dxvk-XXXXXX)
    curl -fL --progress-bar "https://github.com/doitsujin/dxvk/releases/download/v1.10.3/dxvk-1.10.3.tar.gz" -o "$TMP_DXVK/dxvk.tar.gz"
    tar -xzf "$TMP_DXVK/dxvk.tar.gz" -C "$TMP_DXVK" --strip-components=1

    cp -f "$TMP_DXVK/x64/"*.dll "$HOME/.bloxxiawine/drive_c/windows/system32/"
    cp -f "$TMP_DXVK/x32/"*.dll "$HOME/.bloxxiawine/drive_c/windows/syswow64/"
    rm -rf "$TMP_DXVK"

    for dll in d3d8 d3d9 d3d10core d3d11 dxgi; do
        wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "$dll" /t REG_SZ /d "native,builtin" /f
    done
fi
wineserver -w
fi

echo "Downloading 2021Studio.7z..."
curl -fL --progress-bar "https://www.bloxxia.de/assets/2021Studio.7z" -o "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio.7z"

echo "Extracting 2021Studio.7z..."
rm -rf "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio"
7z x "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio.7z" -o"$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio" -y >/dev/null

STUDIO_EXE=$(find "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio" -iname "*Studio*.exe" ! -iname "*Launcher*" -type f -print -quit)
if [ -z "$STUDIO_EXE" ]; then
    STUDIO_EXE=$(find "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio" -iname "*.exe" -type f -print -quit)
fi

if [ -z "$STUDIO_EXE" ]; then
    echo "Error: No Studio executable found inside 2021Studio.7z."
    exit 1
fi

REL_PATH="${STUDIO_EXE#$HOME/.bloxxiawine/drive_c/}"
WIN_PATH="C:\\${REL_PATH//\//\\}"
DESKTOP_WIN_PATH="${WIN_PATH//\\/\\\\}"

DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"

mkdir -p "$HOME/.local/share/icons"
ICON_PATH="$HOME/.local/share/icons/bloxxiastudio.png"

TMP_DIR=$(mktemp -d /tmp/bloxxia-icon-XXXXXX)
7z e -y "$STUDIO_EXE" ".rsrc/ICON/*" -o"$TMP_DIR" >/dev/null 2>&1 || true
BEST_ICO=$(ls -S "$TMP_DIR"/* 2>/dev/null | head -n 1)
if [ -n "$BEST_ICO" ]; then
    if command -v magick >/dev/null 2>&1; then
        magick "$BEST_ICO" -thumbnail 256x256 "$ICON_PATH" 2>/dev/null || true
    elif command -v convert >/dev/null 2>&1; then
        convert "$BEST_ICO" -thumbnail 256x256 "$ICON_PATH" 2>/dev/null || true
    else
        cp -f "$BEST_ICO" "$ICON_PATH"
    fi
fi
rm -rf "$TMP_DIR"

if [ -f "$ICON_PATH" ]; then
    ICON_LINE="Icon=$ICON_PATH"
else
    ICON_LINE="Icon=wine"
fi

mkdir -p "$HOME/.local/bin"

cat <<EOF > "$HOME/.local/bin/bloxxiastudio"
#!/bin/bash
env WINEPREFIX="$HOME/.bloxxiawine" wine "$WIN_PATH" "\$@"
EOF
chmod +x "$HOME/.local/bin/bloxxiastudio"

mkdir -p "$HOME/.local/share/applications"

cat <<EOF > "$HOME/.local/share/applications/bloxxiastudio.desktop"
[Desktop Entry]
Name=Bloxxia Studio
Exec=env WINEPREFIX="$HOME/.bloxxiawine" wine "$DESKTOP_WIN_PATH"
$ICON_LINE
Type=Application
Terminal=false
Categories=Development;
EOF

if [ -d "$DESKTOP_DIR" ]; then
    cp "$HOME/.local/share/applications/bloxxiastudio.desktop" "$DESKTOP_DIR/Bloxxia Studio.desktop"
    chmod +x "$DESKTOP_DIR/Bloxxia Studio.desktop"
    if command -v gio >/dev/null 2>&1; then
        gio set "$DESKTOP_DIR/Bloxxia Studio.desktop" metadata::trusted true 2>/dev/null || true
    fi
fi

cat <<EOF > "$HOME/.local/bin/bloxxiastudio-uninstall"
#!/bin/bash
set -e

echo "Stopping any running Bloxxia processes..."
if [ -d "$HOME/.bloxxiawine" ]; then
    WINEPREFIX="$HOME/.bloxxiawine" wineserver -k 2>/dev/null || true
fi

echo "Removing Studio files and shortcuts..."
rm -f "$DESKTOP_DIR/Bloxxia Studio.desktop"
rm -f "$HOME/.local/share/applications/bloxxiastudio.desktop"
rm -f "$HOME/.local/share/applications/bloxxiastudio-uninstall.desktop"
rm -f "$HOME/.local/share/icons/bloxxiastudio.png"
rm -f "$HOME/.local/bin/bloxxiastudio"
rm -f "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio.7z"
rm -rf "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio"

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

if [ ! -f "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/BloxxiaLauncher.exe" ]; then
    echo "Removing Wine prefix at $HOME/.bloxxiawine..."
    rm -rf "$HOME/.bloxxiawine"
fi

rm -f "$HOME/.local/bin/bloxxiastudio-uninstall"
echo "Bloxxia Studio has been uninstalled!"
EOF

chmod +x "$HOME/.local/bin/bloxxiastudio-uninstall"

cat <<EOF > "$HOME/.local/share/applications/bloxxiastudio-uninstall.desktop"
[Desktop Entry]
Name=Uninstall Bloxxia Studio
Exec=$HOME/.local/bin/bloxxiastudio-uninstall
$ICON_LINE
Type=Application
Terminal=true
Categories=Development;
EOF

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

sleep 15 && echo "Done!"
echo "To open Studio, run 'bloxxiastudio' in your terminal or open 'Bloxxia Studio' from your Desktop / application menu."
echo "To uninstall, run 'bloxxiastudio-uninstall' in your terminal or select 'Uninstall Bloxxia Studio' in your application menu."
