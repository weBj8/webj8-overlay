# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: elyterminal.eclass
# @MAINTAINER:
# osustllok@gmail.com
# @SUPPORTED_EAPIS: 8
# @BLURB: Build ELYTerminal from release or live sources
# @DESCRIPTION:
# Common build phases and dependencies for ELYTerminal.

case ${EAPI} in
	8) ;;
	*) die "Unsupported EAPI ${EAPI}" ;;
esac

RUST_MIN_VER="1.100.0"
inherit cargo desktop xdg
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/ELY-Open-Source/ELYTerminal.git"
else
	SRC_URI="
		https://github.com/ELY-Open-Source/ELYTerminal/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
		${CARGO_CRATE_URIS}
	"
	S="${WORKDIR}/ELYTerminal-${PV}"
	KEYWORDS="~amd64"
fi

EXPORT_FUNCTIONS src_unpack src_prepare src_configure src_install

DESCRIPTION="GPU-accelerated terminal built with GPUI"
HOMEPAGE="https://github.com/ELY-Open-Source/ELYTerminal"
LICENSE="MIT Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD-2 BSD CC0-1.0
	ISC MPL-2.0 UoI-NCSA Unicode-3.0 ZLIB BZIP2 OFL-1.1"
SLOT="0"
# Integration tests require a running compositor and input methods.
RESTRICT="test"

DEPEND="
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype:2
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
"
RDEPEND="${DEPEND}
	!x11-terms/elyterminal-bin
	media-libs/vulkan-loader
	x11-misc/xdg-utils
"
BDEPEND="virtual/pkgconfig"

elyterminal_src_unpack() {
	if [[ ${PV} == 9999 ]]; then
		git-r3_src_unpack
		cargo_live_src_unpack
	else
		cargo_src_unpack
	fi
}

elyterminal_src_prepare() {
	default
	if [[ ${PV} != 9999 ]]; then
		# Cargo cannot replace git sources inside [patch.crates-io] offline.
		local crate uri commit dir
		for crate in "${!GIT_CRATES[@]}"; do
			IFS=";" read -r uri commit dir <<< "${GIT_CRATES[${crate}]}"
			sed -i "/^${crate}[[:space:]]*=/s|git = \"${uri}\\(\\.git\\)\\?\", rev = \"${commit}\"|path = \"${WORKDIR}/${dir//%commit%/${commit}}\"|" \
				Cargo.toml || die
		done
		cargo_update_crates
	fi
}

elyterminal_src_configure() {
	cargo_src_configure --frozen
}

elyterminal_src_install() {
	dobin "$(cargo_target_dir)/elyterminal"
	domenu packaging/linux/com.zacharyzhang.elyterminal.desktop
	newicon -s scalable assets/icons/elyterminal.svg com.zacharyzhang.elyterminal.svg
	doman packaging/linux/elyterminal.1
	dodoc README.md LICENSE LICENSE-GHOSTTY assets/fonts/*LICENSE.txt
	newdoc assets/themes/LICENSE themes-LICENSE
	newdoc vendor/xim-ctext/tables/LICENSE libX11-lcUniConv
	newdoc packaging/linux/FreeType-LICENSE.txt FreeType-LICENSE.txt
}
