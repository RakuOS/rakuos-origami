# rakuos-origami

This repo holds and builds the Origami RakuOS Atomic cloud native images: the
Origami desktop (compositor, shell, Qt style, settings app, portal and its own
login screen on greetd) and Origami's own apps: Files (origami-files),
Terminal (origami-term), System Monitor (origami-monitor), Photos
(origami-photos), Music (origami-music), Video (origami-video), Archives (origami-archives), Text Editor (origami-editor),
Calendar (origami-cal),
Document Viewer (origami-viewer) and Disks (origami-disks, the partition manager). GTK 3 apps' menu bars go to
Origami's global menu through origami-gtk.

The package list is the one `rakuos setup-origami` installs on an existing
RakuOS system (rakuos-core's `data/scripts/setup-origami`); keep
`build_files/build.sh` in step with it.

- `build_files/build.sh` installs the packages and enables the Origami login
  screen (`origami-greeter.service`, which runs greetd with the greeter's own
  `/etc/greetd/origami-greeter.toml`).
- Color emoji: Fedora's COLRv1 font is replaced by Google's bitmap
  `NotoColorEmoji.ttf`, pinned to a noto-emoji release tag (`NOTO_EMOJI_TAG` in
  `build.sh`), so programs that cannot draw COLRv1 still show color emoji.
  The COSMIC image does the same.
- It uses the Qt versions of RakuOS System, the Software Center and the Welcome
  app and the `rakuos-release-origami` identity (needs rakuos-release with the
  `origami` subpackages).
- The images are built FROM the matching `rakuos-base` image (v2, v3, v4 and
  the NVIDIA flavors) by the one Containerfile; CI picks the flavor with build
  args. GitLab is the source of truth; GitHub Actions builds the same images.
