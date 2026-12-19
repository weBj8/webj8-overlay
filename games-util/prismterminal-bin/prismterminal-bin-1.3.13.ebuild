# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit unpacker xdg

DESCRIPTION="Keyboard configurator for PrismTerminal devices"
HOMEPAGE="https://support.kagamistudio.com/"
SRC_URI="https://support.kagamistudio.com/uploads/downloads/PrismTerminal/PrismTerminal-v${PV}-linux64-85d549f3dc034d8894e5b46c43952838.deb -> ${P}-amd64.deb"
S="${WORKDIR}"

LICENSE="all-rights-reserved"
SLOT="0"
KEYWORDS="-* ~amd64"
REQUIRED_USE="elibc_glibc"
RESTRICT="bindist mirror strip"

RDEPEND="
	dev-libs/glib:2
	dev-libs/libayatana-appindicator
	|| (
		dev-libs/openssl-compat:3
		dev-libs/openssl:0/3
	)
	dev-libs/wayland
	media-libs/alsa-lib
	net-libs/libsoup:3.0
	net-libs/webkit-gtk:4.1
	sys-apps/dbus
	>=sys-libs/glibc-2.35
	virtual/libudev:0/1
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-themes/hicolor-icon-theme
"

QA_PREBUILT="usr/bin/prismterminal-tauri"

src_install() {
	cp -a usr "${ED}" || die
}
