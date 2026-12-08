#!/bin/bash

set -ouex pipefail

# The Origami desktop image: Origami (its compositor, shell, Qt style,
# settings app and portal, and its own login screen on greetd) and the KDE
# apps Origami ships until it has apps of its own. The package list is the one
# `rakuos setup-origami` installs on an existing RakuOS system (rakuos-core's
# data/scripts/setup-origami); keep the two in step.

# On the staging branch (RAKUOS_STAGING=1, set via --build-arg from CI)
# install the staging os-release identity instead of the stable one, so
# staging images identify themselves as "RakuOS Origami Staging".
RAKUOS_RELEASE_PKG="rakuos-release-origami"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_RELEASE_PKG="rakuos-release-origami-staging"
fi

# Same for RakuOS System: staging images install its -staging build (from
# rakuos-system's staging branch), which provides the stable name. Origami is
# not Plasma, so the Qt versions of RakuOS System, the Software Center and the
# Welcome app are used (the Kirigami ones are for Plasma).
RAKUOS_SYSTEM_PKG="rakuos-system-qt"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_SYSTEM_PKG="rakuos-system-staging-qt"
fi

# And for the Software Center and the Welcome app.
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
# session files; origami-shell is the shell (Quickshell runs it); origami-qt and
# origami-qt5 give Qt 6 and Qt 5 apps their look; origami-settings is the
# settings app; origami-files is the file manager (Files, the default for
# folders; Dolphin is no longer shipped); origami-term is the terminal (Terminal,
# with container tabs); origami-gtk puts the menu bars of
# GTK 3 apps into the global menu (the session loads it through GTK_MODULES);
# xdg-desktop-portal-origami does screen casting and screenshots;
# origami-greeter is the login screen, a greetd greeter.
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
  origami-archives \
  origami-gtk \
  xdg-desktop-portal-origami \
  origami-greeter \
  greetd \
  ${RAKUOS_RELEASE_PKG} \
  ${RAKUOS_SOFTWARE_PKG} \
  ${RAKUOS_SYSTEM_PKG} \
  ${RAKUOS_WELCOME_PKG}

# The KDE apps Origami ships until it has apps of its own (editor and
# documents; the system monitor is origami-monitor, pictures open in
# origami-photos and archives in origami-archives). Without weak
# dependencies, which would pull in more of Plasma; the same as setup-origami.
rum install -y --no-recommends \
  kate \
  okular \
  ffmpegthumbnailer

# What those apps need but only recommend (so --no-recommends skips them):
# - kf6-qqc2-desktop-style: the org.kde.desktop Qt Quick style that Kirigami
#   apps use on Origami (origami-settings points KDE apps at it); without it
#   they fail with 'module "org.kde.desktop" is not installed'.
# - kio-extras: KDE's thumbnailers (images and more) and KIO workers
#   (smb, sftp, ...) for the KDE apps; kdegraphics-thumbnailers: PDF,
#   PostScript and RAW previews; ffmpegthumbs: video previews.
# - kf6-kimageformats, qt6-qtimageformats: AVIF, HEIF, JXL, WebP, TIFF, PSD
#   and more for Photos, Files and every Qt app.
rum install -y --no-recommends \
  kf6-qqc2-desktop-style \
  kio-extras \
  kdegraphics-thumbnailers \
  ffmpegthumbs \
  kf6-kimageformats \
  qt6-qtimageformats

## Color emoji: Fedora's package only ships the COLRv1 (vector) font, and
## programs that cannot draw COLRv1 fall back to the black-and-white Noto
## Emoji. Google's bitmap font works in every toolkit (the COSMIC image does
## the same). Pinned to a noto-emoji release so builds do not change under us;
## raise the tag when a new release is wanted.
NOTO_EMOJI_TAG=v2026-09-24-unicode18_0
rum remove -y google-noto-color-emoji-fonts
mkdir -p /usr/share/fonts/google-noto-color-emoji-fonts
curl -fL --retry 3 -o /usr/share/fonts/google-noto-color-emoji-fonts/NotoColorEmoji.ttf \
  "https://github.com/googlefonts/noto-emoji/raw/${NOTO_EMOJI_TAG}/2D/fonts/NotoColorEmoji.ttf"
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
[ -x /usr/bin/origami-archives ] || { echo "ERROR: origami-archives is not in /usr/bin"; exit 1; }
[ -x /usr/bin/origami-term ] || { echo "ERROR: origami-term is not in /usr/bin"; exit 1; }
[ -f /usr/lib64/gtk-3.0/modules/liborigami-gtk-module.so ] || { echo "ERROR: the origami-gtk module is missing (/usr/lib64/gtk-3.0/modules/liborigami-gtk-module.so)"; exit 1; }
# RakuOS's Origami defaults (/usr/share/origami/defaults, under each user's
# ~/.config/origami) name a wallpaper, themes and fonts: they must exist.
for f in /usr/share/backgrounds/rakuos/RakuOS-Chojiro.jpg /usr/share/icons/Colloid-Dark/index.theme /usr/share/icons/Bibata-Modern-Ice/index.theme /usr/share/origami-shell/layouts/redmond-classic.toml; do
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
