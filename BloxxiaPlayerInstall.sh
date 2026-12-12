#!/bin/bash
# Copyright (c) 2026 Torpehdo
# Licensed under the BSD 3-Clause License. See LICENSE file in the project root. https://github.com/Bloxxia/Bloxxia-for-Linux

set -e

export WINEPREFIX="$HOME/.bloxxiawine"
export WINEARCH="win64"
export WINEDLLOVERRIDES="mscoree,mshtml="

if [ ! -d "$HOME/.bloxxiawine" ]; then
    echo "Creating isolated Wine prefix at $HOME/.bloxxiawine..."
    wineboot --init
    wineserver -w

    echo "Removing host filesystem access..."
    rm -f "$HOME/.bloxxiawine/dosdevices/z:"

    for dir in "Desktop" "Documents" "Downloads" "Music" "Pictures" "Videos"; do
        TARGET_DIR="$HOME/.bloxxiawine/drive_c/users/$USER/$dir"
        if [ -L "$TARGET_DIR" ]; then
            rm -f "$TARGET_DIR"
        fi
        mkdir -p "$TARGET_DIR"
    done

    echo "Configuring OpenGL renderer..."
    wine reg add "HKEY_CURRENT_USER\Software\Wine\Direct3D" /v "renderer" /t REG_SZ /d "gl" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "d3d9" /t REG_SZ /d "builtin" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "d3d10core" /t REG_SZ /d "builtin" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "d3d11" /t REG_SZ /d "builtin" /f
    wine reg add "HKEY_CURRENT_USER\Software\Wine\DllOverrides" /v "dxgi" /t REG_SZ /d "builtin" /f
    wineserver -w
fi

echo "Downloading BloxxiaLauncher.exe..."
curl -fL --progress-bar "https://github.com/bloxxia/cdnbloxxia/raw/refs/heads/main/BloxxiaLauncher.exe" -o "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/BloxxiaLauncher.exe"

mkdir -p "$HOME/.local/share/icons"
curl -fsL "https://www.bloxxia.de/img/bloxxiaonew.png" -o "$HOME/.local/share/icons/bloxxiaplayer.png" || true

mkdir -p "$HOME/.local/share/applications"

cat <<EOF > "$HOME/.local/share/applications/bloxxiaclient.desktop"
[Desktop Entry]
Name=Bloxxia Client
Exec=env WINEPREFIX="$HOME/.bloxxiawine" wine "C:\\\\users\\\\$USER\\\\Documents\\\\BloxxiaLauncher.exe" %u
Type=Application
Terminal=false
MimeType=x-scheme-handler/bloxxiaclient;
NoDisplay=true
EOF

xdg-mime default bloxxiaclient.desktop x-scheme-handler/bloxxiaclient
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

echo "Launching BloxxiaLauncher.exe..."
wine "C:\\users\\$USER\\Documents\\BloxxiaLauncher.exe" &

mkdir -p "$HOME/.local/bin"

cat <<EOF > "$HOME/.local/bin/bloxxia-uninstall"
#!/bin/bash
set -e

echo "Stopping any running Bloxxia processes..."
if [ -d "$HOME/.bloxxiawine" ]; then
    WINEPREFIX="$HOME/.bloxxiawine" wineserver -k 2>/dev/null || true
fi

echo "Removing URL handler and shortcuts..."
rm -f "$HOME/.local/share/applications/bloxxiaclient.desktop"
rm -f "$HOME/.local/share/applications/bloxxia-uninstall.desktop"
rm -f "$HOME/.local/share/icons/bloxxiaplayer.png"

if [ -f "$HOME/.config/mimeapps.list" ]; then
    sed -i '/x-scheme-handler\/bloxxiaclient/d' "$HOME/.config/mimeapps.list"
fi

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

if [ ! -f "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio.7z" ] && [ ! -d "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/2021Studio" ]; then
    echo "Removing Wine prefix at $HOME/.bloxxiawine..."
    rm -rf "$HOME/.bloxxiawine"
else
    rm -f "$HOME/.bloxxiawine/drive_c/users/$USER/Documents/BloxxiaLauncher.exe"
    rm -rf "$HOME/.bloxxiawine/drive_c/users/$USER/AppData/Local/Bloxxia"
fi

rm -f "$HOME/.local/bin/bloxxia-uninstall"
echo "Bloxxia Player has been uninstalled!"
EOF

chmod +x "$HOME/.local/bin/bloxxia-uninstall"

cat <<EOF > "$HOME/.local/share/applications/bloxxia-uninstall.desktop"
[Desktop Entry]
Name=Uninstall Bloxxia
Exec=$HOME/.local/bin/bloxxia-uninstall
Icon=$HOME/.local/share/icons/bloxxiaplayer.png
Type=Application
Terminal=true
Categories=Game;
EOF

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

sleep 15 && echo "Done!"
echo "To uninstall, run 'bloxxia-uninstall' in your terminal or select 'Uninstall Bloxxia' in your application menu."
