#!/bin/bash

set -ouex pipefail

# The Origami desktop image: Origami (its compositor, shell, Qt style,
# settings app and portal, its own apps, and its own login screen on greetd).
# The package list is the one
# `rakuos setup-origami` installs on an existing RakuOS system (rakuos-core's
# data/scripts/setup-origami); keep the two in step.

# On the staging branch (RAKUOS_STAGING=1, set via --build-arg from CI)
# install the staging os-release identity instead of the stable one, so
# staging images identify themselves as "RakuOS Origami Staging".
RAKUOS_RELEASE_PKG="rakuos-release-origami"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_RELEASE_PKG="rakuos-release-origami-staging"
fi

# Same for the Software Center and the Welcome app: staging images install
# their -staging builds. Origami is not Plasma, so the Qt versions are used
# (the Kirigami ones are for Plasma). RakuOS System is not installed: its pages
# are part of Origami Settings.
RAKUOS_SOFTWARE_PKG="rakuos-software-qt"
RAKUOS_WELCOME_PKG="rakuos-welcome-qt"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_SOFTWARE_PKG="rakuos-software-staging-qt"
    RAKUOS_WELCOME_PKG="rakuos-welcome-staging-qt"
fi

# Terra ships disabled by default (third-party repos are opt-in), so enable
# it here in case any packages below come from Terra; post-build.sh disables
# it again before the image is finalized.
rum config-manager --default --set-enabled terra
# RPM Fusion is disabled in the base image too; turn its default repos back
# on (the list base post-build.sh recorded). post-build.sh disables them again.
rum config-manager --default --set-enabled $(cat /usr/share/rakuos/rpmfusion-default-repos)

## Install packages
# Origami: origami-session pulls in origami-compositor, the portals and the
# session files; origami-shell is the shell (origami-shell-host runs it); origami-qt and
# origami-qt5 give Qt 6 and Qt 5 apps their look; origami-settings is the
# settings app; origami-files is the file manager (Files, the default for
# folders; Dolphin is no longer shipped); origami-term is the terminal (Terminal,
# with container tabs); origami-gtk puts the menu bars of
# GTK 3 apps into the global menu (the session loads it through GTK_MODULES);
# xdg-desktop-portal-origami does screen casting and screenshots;
# origami-greeter is the login screen, a greetd greeter. tuned-ppd gives
# tuned the power profiles API that the Power settings and the battery popup
# switch the power mode with (tuned and tuned-ppd are enabled by the presets).
rum install -y \
  origami-session \
  origami-compositor \
  origami-shell \
  origami-qt \
  origami-qt5 \
  origami-settings \
  origami-files \
  origami-term \
  origami-monitor \
  origami-photos \
  origami-music \
  origami-video \
  origami-archives \
  origami-editor \
  origami-cal \
  origami-clock \
  origami-calculator \
  origami-emoji \
  origami-charmap \
  origami-colorpicker \
  origami-connect \
  origami-viewer \
  origami-disks \
  origami-gtk \
  xdg-desktop-portal-origami \
  origami-greeter \
  greetd \
  tuned-ppd \
  ${RAKUOS_RELEASE_PKG} \
  ${RAKUOS_SOFTWARE_PKG} \
  ${RAKUOS_WELCOME_PKG}

# Thumbnails of videos and the icons of Windows programs, and AVIF, HEIF, JXL, WebP and TIFF for Photos, Files and
# every Qt app; the same as setup-origami.
rum install -y --no-recommends \
  ffmpegthumbnailer \
  python3-icoextract \
  origami-imageformats \
  qt6-qtimageformats \
  qt6-qtquick3d

## Color emoji: Fedora's package only ships the COLRv1 (vector) font, and
## programs that cannot draw COLRv1 fall back to the black-and-white Noto
## Emoji. Google's bitmap font works in every toolkit (the COSMIC image does
## the same). Pinned to a noto-emoji release so builds do not change under us;
## raise the tag when a new release is wanted, and look at the emoji picker then:
## Qt 6.12 cannot open the font of v2026-09-24-unicode18_0, and every Qt program
## shows black-and-white emoji with it.
NOTO_EMOJI_TAG=v2.051
rum remove -y google-noto-color-emoji-fonts
mkdir -p /usr/share/fonts/google-noto-color-emoji-fonts
curl -fL --retry 3 -o /usr/share/fonts/google-noto-color-emoji-fonts/NotoColorEmoji.ttf \
  "https://github.com/googlefonts/noto-emoji/raw/${NOTO_EMOJI_TAG}/fonts/NotoColorEmoji.ttf"
fc-cache -f /usr/share/fonts/google-noto-color-emoji-fonts
[ "$(stat -c %s /usr/share/fonts/google-noto-color-emoji-fonts/NotoColorEmoji.ttf)" -gt 5000000 ] || { echo "ERROR: the color emoji font did not download whole"; exit 1; }

## Checks: an image without its desktop is broken, fail the build instead
[ -x /usr/bin/origami-session ] || { echo "ERROR: origami-session is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-compositor ] || { echo "ERROR: origami-compositor is not in /usr/bin"; exit 1; }
[ -f /usr/share/wayland-sessions/origami.desktop ] || { echo "ERROR: the Origami session file is missing (/usr/share/wayland-sessions/origami.desktop)"; exit 1; }
[ -x /usr/bin/origami-greeter-session ] || { echo "ERROR: origami-greeter-session is not in /usr/bin"; exit 1; }
[ -f /usr/lib/systemd/system/origami-greeter.service ] || { echo "ERROR: origami-greeter.service is missing"; exit 1; }
[ -f /etc/greetd/origami-greeter.toml ] || { echo "ERROR: /etc/greetd/origami-greeter.toml is missing"; exit 1; }
[ -x /usr/bin/origami-files ] || { echo "ERROR: origami-files is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-monitor ] || { echo "ERROR: origami-monitor is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-photos ] || { echo "ERROR: origami-photos is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-music ] || { echo "ERROR: origami-music is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-video ] || { echo "ERROR: origami-video is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-cal ] || { echo "ERROR: origami-cal is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-viewer ] || { echo "ERROR: origami-viewer is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-disks ] || { echo "ERROR: origami-disks is not in /usr/bin"; exit 1; }
[ -x /usr/libexec/origami-disks/origami-disks-helper ] || { echo "ERROR: the origami-disks helper is missing"; exit 1; }
[ -x /usr/bin/origami-archives ] || { echo "ERROR: origami-archives is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-term ] || { echo "ERROR: origami-term is not in /usr/bin"; exit 1; }
[ -f /usr/lib64/gtk-3.0/modules/liborigami-gtk-module.so ] || { echo "ERROR: the origami-gtk module is missing (/usr/lib64/gtk-3.0/modules/liborigami-gtk-module.so)"; exit 1; }
# RakuOS's Origami defaults (/usr/share/origami/defaults, under each user's
# ~/.config/origami) name a wallpaper, themes and fonts: they must exist.
for f in /usr/share/backgrounds/rakuos/RakuOS-Chojiro.jpg /usr/share/icons/Colloid-Dark/index.theme /usr/share/icons/Bibata-Modern-Ice/index.theme /usr/share/origami/themes/redmond-classic/layout.toml; do
    [ -f "$f" ] || { echo "ERROR: $f (named in /usr/share/origami/defaults) is missing"; exit 1; }
done
# The family list is read once: under pipefail, `fc-list | grep -q` fails when
# grep finds the name early and fc-list dies of SIGPIPE.
families=$(fc-list : family | tr ',' '\n')
for font in "Inter" "Maple Mono NF"; do
    grep -qxF "$font" <<<"$families" || { echo "ERROR: the font $font (named in /usr/share/origami/defaults/appearance.conf) is missing"; exit 1; }
done
origami-compositor --check-config >/dev/null || { echo "ERROR: /usr/share/origami/defaults/config.toml does not check"; exit 1; }

## Enable Services
# The login screen: origami-greeter ships its own greetd configuration and
# service (greetd --config /etc/greetd/origami-greeter.toml), like
# cosmic-greeter, so only that service is enabled; plain greetd.service stays
# off (both are display-manager.service).
systemctl disable greetd.service 2>/dev/null || true
systemctl enable origami-greeter.service
