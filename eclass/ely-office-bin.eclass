# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: ely-office-bin.eclass
# @MAINTAINER:
# osustllok@gmail.com
# @SUPPORTED_EAPIS: 8
# @BLURB: Install upstream Linux ElyOffice release bundles
# @DESCRIPTION:
# Preserves the private engine and library layout of the upstream deb payload.

case ${EAPI} in
	8) ;;
	*) die "Unsupported EAPI ${EAPI}" ;;
esac

inherit unpacker xdg
EXPORT_FUNCTIONS src_unpack src_install

ELY_APP=${PN%-bin}
HOMEPAGE="https://github.com/ELY-Open-Source/ElyOffice"
SRC_URI="https://github.com/ELY-Open-Source/ElyOffice/releases/download/v${PV}/ely-office_${PV}-1_amd64.deb"
S="${WORKDIR}"
LICENSE="MIT Apache-2.0 BSD BSD-2 ISC LGPL-2.1 OFL-1.1 ZLIB"
case ${ELY_APP} in
	ely-doc|ely-table|ely-show) LICENSE+=" MPL-2.0" ;;
	ely-pdf|ely-mark) LICENSE+=" AGPL-3" ;;
esac
case ${ELY_APP} in
	ely-tree|ely-mark) LICENSE+=" GPL-2" ;;
esac
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="elibc_glibc"
RESTRICT="bindist strip"
QA_PREBUILT="opt/ely-office/${ELY_APP}/*"

RDEPEND="
	!app-office/${ELY_APP}
	app-crypt/mit-krb5
	dev-libs/expat
	dev-libs/gmp:0
	dev-libs/libgpg-error
	dev-libs/wayland
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/freetype:2
	media-libs/harfbuzz
	media-libs/mesa
	media-libs/vulkan-loader
	media-libs/libglvnd
	dev-libs/fribidi
	net-misc/curl
	sys-apps/util-linux
	>=sys-libs/glibc-2.28
	virtual/zlib
	virtual/libintl
	x11-libs/libX11
	x11-libs/libxcb
	x11-misc/xdg-utils
"
BDEPEND="$(unpacker_src_uri_depends)"

ely-office-bin_src_unpack() {
	unpack_deb ${A}
}

ely-office-bin_src_install() {
	dodir /opt/ely-office /usr/bin /usr/share/applications /usr/share/icons/hicolor/512x512/apps
	cp -a "opt/ely-office/${ELY_APP}" "${ED}/opt/ely-office/" || die
	case ${ELY_APP} in
		ely-doc|ely-table|ely-show)
			# Upstream 0.1.17+ shares /opt/ely-office/libreoffice; keep each -bin self-contained.
			rm -f "${ED}/opt/ely-office/${ELY_APP}/bin/libreoffice" || die
			cp -a opt/ely-office/libreoffice "${ED}/opt/ely-office/${ELY_APP}/bin/libreoffice" || die
			;;
	esac
	cp -a "usr/bin/${ELY_APP}" "${ED}/usr/bin/" || die
	cp -a "usr/share/applications/${ELY_APP}.desktop" "${ED}/usr/share/applications/" || die
	cp -a "usr/share/icons/hicolor/512x512/apps/${ELY_APP}.png" "${ED}/usr/share/icons/hicolor/512x512/apps/" || die
}
