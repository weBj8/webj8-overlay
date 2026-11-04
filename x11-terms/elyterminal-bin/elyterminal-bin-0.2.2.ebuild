# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

MY_P="ELYTerminal-${PV}-linux-x86_64"
DESCRIPTION="GPU-accelerated terminal built with GPUI (upstream binary)"
HOMEPAGE="https://github.com/ELY-Open-Source/ELYTerminal"
SRC_URI="https://github.com/ELY-Open-Source/ELYTerminal/releases/download/v${PV}/${MY_P}.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="MIT Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD-2 BSD CC0-1.0
	ISC MPL-2.0 UoI-NCSA Unicode-3.0 ZLIB BZIP2 OFL-1.1"
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="elibc_glibc"
RESTRICT="bindist strip"
QA_PREBUILT="usr/bin/elyterminal"

RDEPEND="
	!x11-terms/elyterminal
	>=sys-libs/glibc-2.35
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype:2
	media-libs/vulkan-loader
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	x11-misc/xdg-utils
"

src_prepare() {
	default
	gunzip elyterminal.1.gz || die
}

src_install() {
	dobin elyterminal
	domenu com.zacharyzhang.elyterminal.desktop
	doicon -s scalable com.zacharyzhang.elyterminal.svg
	doman elyterminal.1
	dodoc -r licenses
}
