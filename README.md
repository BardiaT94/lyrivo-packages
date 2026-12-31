# Lyrivo's packages for Linux

The apt, dnf and pacman repositories of [Lyrivo](https://github.com/BardiaT94/Lyrivo), a music player. One line adds
the right one and installs Lyrivo:

```sh
curl -fsSL https://bardiat94.github.io/lyrivo-packages/install.sh | sh
```

From then on it is a normal package, `lyrivo`, and is updated with the rest of your system. It needs Ubuntu 24.04,
Debian 13, Fedora 40, Arch or anything newer, on a 64-bit Intel or AMD computer.

## By hand

**Debian, Ubuntu, Mint**

```sh
sudo install -d /etc/apt/keyrings
curl -fsSL https://bardiat94.github.io/lyrivo-packages/lyrivo.gpg | sudo tee /etc/apt/keyrings/lyrivo.gpg > /dev/null
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/lyrivo.gpg] https://bardiat94.github.io/lyrivo-packages/apt stable main" | sudo tee /etc/apt/sources.list.d/lyrivo.list
sudo apt update && sudo apt install lyrivo
```

**Fedora**

```sh
sudo tee /etc/yum.repos.d/lyrivo.repo <<'END'
[lyrivo]
name=Lyrivo
baseurl=https://bardiat94.github.io/lyrivo-packages/rpm
enabled=1
gpgcheck=0
repo_gpgcheck=1
gpgkey=https://bardiat94.github.io/lyrivo-packages/lyrivo.asc
END
sudo dnf install lyrivo
```

**Arch**

```sh
curl -fsSL https://bardiat94.github.io/lyrivo-packages/lyrivo.asc | sudo pacman-key --add -
sudo pacman-key --lsign-key 7C1777FA4FCE7226513BA579AF822B96CA7EC688
printf '\n[lyrivo]\nSigLevel = Required\nServer = https://bardiat94.github.io/lyrivo-packages/arch/$arch\n' | sudo tee -a /etc/pacman.conf
sudo pacman -Syu lyrivo
```

## Take it away

| System | Lyrivo | The repository |
|---|---|---|
| Debian, Ubuntu, Mint | `sudo apt remove lyrivo` | `sudo rm /etc/apt/sources.list.d/lyrivo.list /etc/apt/keyrings/lyrivo.gpg` |
| Fedora | `sudo dnf remove lyrivo` | `sudo rm /etc/yum.repos.d/lyrivo.repo` |
| Arch | `sudo pacman -Rs lyrivo` | delete the three lines from `[lyrivo]` on in `/etc/pacman.conf` |

The lists of packages are signed with the key `7C1777FA4FCE7226513BA579AF822B96CA7EC688`. They say what each package has to be, and the packages
themselves come from Lyrivo's [releases](https://github.com/BardiaT94/Lyrivo/releases).
