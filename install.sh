#!/bin/sh
# Installs Lyrivo on Linux:
#
#     curl -fsSL https://bardiat94.github.io/lyrivo-packages/install.sh | sh
#
# With apt, dnf or pacman it adds Lyrivo's repository, and from then on Lyrivo is updated with the
# rest of the system. On any other Linux it installs Lyrivo for this user alone.
set -eu
url=https://bardiat94.github.io/lyrivo-packages
key=7C1777FA4FCE7226513BA579AF822B96CA7EC688

# All of it in a function: a download that breaks off half way runs nothing.
main() {
    [ "$(uname -s)" = Linux ] || stop "this is for Linux. For other systems see https://github.com/BardiaT94/Lyrivo#install"
    [ "$(uname -m)" = x86_64 ] || stop "there is a Lyrivo for x86_64 only, and this computer is $(uname -m)."
    if [ "$(id -u)" = 0 ]; then root=; elif command -v sudo >/dev/null; then root=sudo; else stop "run this as root, as there is no sudo."; fi
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT

    if command -v apt-get >/dev/null; then
        get lyrivo.gpg
        $root install -Dm644 "$work/lyrivo.gpg" /etc/apt/keyrings/lyrivo.gpg
        echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/lyrivo.gpg] $url/apt stable main" | $root tee /etc/apt/sources.list.d/lyrivo.list >/dev/null
        $root apt-get update
        $root apt-get install -y lyrivo || stop "apt could not install it. It needs Ubuntu 24.04, Debian 13 or newer."
    elif command -v dnf >/dev/null; then
        printf '[lyrivo]\nname=Lyrivo\nbaseurl=%s/rpm\nenabled=1\ngpgcheck=0\nrepo_gpgcheck=1\ngpgkey=%s/lyrivo.asc\n' "$url" "$url" | $root tee /etc/yum.repos.d/lyrivo.repo >/dev/null
        $root dnf install -y lyrivo || stop "dnf could not install it. It needs Fedora 40 or newer."
    elif command -v pacman >/dev/null; then
        get lyrivo.asc
        $root pacman-key --add "$work/lyrivo.asc"
        $root pacman-key --lsign-key $key
        grep -q '^\[lyrivo\]' /etc/pacman.conf || printf '\n[lyrivo]\nSigLevel = Required\nServer = %s/arch/$arch\n' "$url" | $root tee -a /etc/pacman.conf >/dev/null
        # With the whole system, as Arch wants it.
        $root pacman -Syu --noconfirm lyrivo
    else
        echo "There is no apt, dnf or pacman here: installing Lyrivo for you alone."
        curl -fsSL https://raw.githubusercontent.com/BardiaT94/Lyrivo/main/packaging/linux/get.sh > "$work/get.sh"
        sh "$work/get.sh"
        exit 0
    fi
    earlier
    echo "Lyrivo is installed. Find it in your menu of programs. Updates come with those of your system."
}

# A Lyrivo in the home folder, from before there were packages, would be started in place of this one.
earlier() {
    id=io.github.bardiat94.Lyrivo
    bin=$HOME/.local/bin
    share=${XDG_DATA_HOME:-$HOME/.local/share}
    if [ -e "$bin/lyrivo" ] && [ -e "$share/applications/$id.desktop" ]; then
        rm -f "$bin/lyrivo" "$bin/lyrivo-sign-in" "$share/applications/$id.desktop" "$share"/icons/hicolor/*/apps/$id.png "$share/icons/hicolor/symbolic/apps/$id-symbolic.svg"
        echo "The Lyrivo in $bin is gone, as this one takes its place. Your library and settings stay."
        if command -v pgrep >/dev/null && pgrep -x lyrivo >/dev/null; then echo "It is still running: choose Exit in its tray menu, then start the new one."; fi
    fi
}

stop() {
    echo "Lyrivo: $1" >&2
    exit 1
}

get() {
    curl -fsSL -o "$work/$1" "$url/$1"
}

main
