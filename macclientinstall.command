#!/bin/bash

# Get your config string from your Web portal and Fill Below
rustdesk_cfg="secure-string"

################################### Please Do Not Edit Below This Line #########################################

# Check this is macOS
if [[ "$(uname)" != "Darwin" ]]; then
    echo "This script is intended for macOS only."
    read -n 1 -s -r -p "Press any key to close..."
    exit 1
fi

RUSTDESK_APP="/Applications/RustDesk.app"
RUSTDESK_BIN="${RUSTDESK_APP}/Contents/MacOS/RustDesk"

# ---- Step 1: install RustDesk.app into /Applications if missing (admin) ----
#
# "do shell script ... with administrator privileges" does not attach a real
# terminal: it buffers all output and returns it as one string only after the
# command finishes, so any \r-based progress output (e.g. curl's default
# download progress bar) can garble the text when Terminal renders it.
# Keeping this elevated part silent (output fully discarded) avoids that.
if [ ! -d "${RUSTDESK_APP}" ]; then
    INSTALL_HELPER="$(mktemp /tmp/rustdesk_install_helper.XXXXXX.sh)"
    cat > "$INSTALL_HELPER" <<'EOS'
#!/bin/bash
set -e
ARCH=$(uname -m)
if [ "$ARCH" = "arm64" ]; then
    DMGARCH="aarch64"
else
    DMGARCH="x86_64"
fi
RDLATEST=$(curl -sS https://api.github.com/repos/rustdesk/rustdesk/releases/latest | grep "tag_name" | awk -F'"' '{print $4}')
cd /tmp
curl -sS -L -o rustdesk.dmg "https://github.com/rustdesk/rustdesk/releases/download/${RDLATEST}/rustdesk-${RDLATEST}-${DMGARCH}.dmg"
MOUNTDIR=$(hdiutil attach rustdesk.dmg -nobrowse | tail -1 | awk '{print $NF}')
cp -R "${MOUNTDIR}/RustDesk.app" /Applications/
hdiutil detach "${MOUNTDIR}" >/dev/null
rm -f rustdesk.dmg
EOS
    chmod +x "$INSTALL_HELPER"

    echo "Menginstall RustDesk, masukkan password Mac Anda jika diminta..."
    osascript -e "do shell script \"'${INSTALL_HELPER}'\" with administrator privileges" >/dev/null 2>&1
    rm -f "$INSTALL_HELPER"

    if [ ! -d "${RUSTDESK_APP}" ]; then
        echo "Gagal menginstall RustDesk (dibatalkan atau terjadi error)."
        echo ""
        echo "Tutup jendela ini dengan menekan tombol apa saja..."
        read -n 1 -s -r
        exit 1
    fi
fi

# ---- Step 2: launch RustDesk as the CURRENT (regular) user first ----
#
# RustDesk's own macOS code requires --get-id/--password/--config/--option to
# run as root (it checks is_installed() && is_root() before allowing them),
# but a root CLI call only lands in the LOGGED-IN user's own config file when
# that user's RustDesk process is already running to receive it over IPC
# (see github.com/rustdesk/rustdesk pull/17600). Without an already-running
# instance, the root call falls back to writing into root's own separate
# profile (/var/root/...), invisible to the user's actual RustDesk app --
# which is exactly why ID/Relay server showed up empty before. So: open the
# app as the regular user and give it a few seconds to start listening
# before issuing any root commands below.
open -a "${RUSTDESK_APP}"
sleep 5

# ---- Step 3: apply password/config/options as ROOT (required by RustDesk) ----
rustdesk_pw=$(LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom 2>/dev/null | head -c 8)

RESULT_FILE="/tmp/.rustdesk_client_install_result"
rm -f "$RESULT_FILE" 2>/dev/null

CONFIG_HELPER="$(mktemp /tmp/rustdesk_config_helper.XXXXXX.sh)"
cat > "$CONFIG_HELPER" <<EOS
#!/bin/bash
{
    rustdesk_id=\$("${RUSTDESK_BIN}" --get-id)
    "${RUSTDESK_BIN}" --password "${rustdesk_pw}"
    "${RUSTDESK_BIN}" --config "${rustdesk_cfg}"
    "${RUSTDESK_BIN}" --option direct-server Y
    echo "RUSTDESK_ID_RESULT=\${rustdesk_id}"
} > "${RESULT_FILE}" 2>&1
chmod 644 "${RESULT_FILE}"
EOS
chmod +x "$CONFIG_HELPER"

echo "Menerapkan konfigurasi RustDesk, masukkan password Mac Anda jika diminta..."
osascript -e "do shell script \"'${CONFIG_HELPER}'\" with administrator privileges" >/dev/null 2>&1
rm -f "$CONFIG_HELPER"

rustdesk_id=""
if [ -f "$RESULT_FILE" ]; then
    rustdesk_id=$(grep "^RUSTDESK_ID_RESULT=" "$RESULT_FILE" | cut -d= -f2)
fi

echo "All done!"
echo ""
echo "..............................................."
# Check if the rustdesk_id is not empty
if [ -n "$rustdesk_id" ]; then
    echo "RustDesk ID: $rustdesk_id"
else
    echo "Failed to get RustDesk ID."
fi

# Echo the value of the password variable
echo "Password: $rustdesk_pw"
echo "..............................................."
echo ""
echo "IMPORTANT: macOS requires manual approval before remote control will work."
echo "Open System Settings > Privacy & Security and grant RustDesk access to:"
echo "  - Screen Recording"
echo "  - Accessibility"
echo "Then quit and reopen RustDesk."

rm -f "$RESULT_FILE" 2>/dev/null

echo ""
echo "Tutup jendela ini dengan menekan tombol apa saja..."
read -n 1 -s -r
