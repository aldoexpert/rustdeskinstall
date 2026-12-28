#!/bin/bash

################################### Please Do Not Edit Below This Line #########################################

# Check this is macOS
if [[ "$(uname)" != "Darwin" ]]; then
    echo "This script is intended for macOS only."
    read -n 1 -s -r -p "Press any key to close..."
    exit 1
fi

RUSTDESK_APP="/Applications/RustDesk.app"

echo "Menutup RustDesk jika sedang berjalan..."
osascript -e 'quit app "RustDesk"' >/dev/null 2>&1
sleep 1
killall RustDesk >/dev/null 2>&1

# ---- Remove the app itself (needs admin because it lives in /Applications) ----
#
# "do shell script ... with administrator privileges" does not attach a real
# terminal and buffers all output into one string, so keep this part silent
# (see macclientinstall.command for the same reasoning).
if [ -d "${RUSTDESK_APP}" ]; then
    UNINSTALL_HELPER="$(mktemp /tmp/rustdesk_uninstall_helper.XXXXXX.sh)"
    cat > "$UNINSTALL_HELPER" <<EOS
#!/bin/bash
rm -rf "${RUSTDESK_APP}"
EOS
    chmod +x "$UNINSTALL_HELPER"

    echo "Menghapus RustDesk.app, masukkan password Mac Anda jika diminta..."
    osascript -e "do shell script \"'${UNINSTALL_HELPER}'\" with administrator privileges" >/dev/null 2>&1
    rm -f "$UNINSTALL_HELPER"
fi

# ---- Clean up leftover config/cache for the CURRENT user (no admin needed) ----
echo "Membersihkan folder konfigurasi yang tersisa..."
rm -rf ~/Library/Preferences/com.carriez.RustDesk
rm -rf ~/Library/Logs/RustDesk
rm -rf ~/Library/Application\ Support/RustDesk

echo ""
echo "..............................................."
if [ ! -d "${RUSTDESK_APP}" ]; then
    echo "RustDesk has been uninstalled and leftover files cleaned up."
else
    echo "Gagal menghapus RustDesk.app (dibatalkan atau terjadi error)."
fi
echo "..............................................."
echo ""
echo "CATATAN: macOS tidak otomatis menghapus izin Privacy & Security."
echo "Cek manual di System Settings > Privacy & Security > Screen Recording"
echo "dan Accessibility, lalu hapus entry RustDesk jika masih ada di list."

echo ""
echo "Tutup jendela ini dengan menekan tombol apa saja..."
read -n 1 -s -r
