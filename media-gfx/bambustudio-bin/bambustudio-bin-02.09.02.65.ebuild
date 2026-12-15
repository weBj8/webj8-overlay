# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop wrapper xdg

MY_PN="BambuStudio"
MY_TIMESTAMP="20261208142859"

DESCRIPTION="PC Software for BambuLab's 3D printers (binary AppImage)"
HOMEPAGE="https://bambulab.com/en/download/studio
	https://github.com/bambulab/BambuStudio"

SRC_URI="
	amd64? (
		https://github.com/bambulab/${MY_PN}/releases/download/v${PV}/${MY_PN}_ubuntu24.04-v${PV}-${MY_TIMESTAMP}.AppImage
			-> ${P}.AppImage
	)
"
S="${WORKDIR}"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="-* ~amd64"
RESTRICT="mirror strip bindist test"

RDEPEND="
	!media-gfx/bambustudio
	dev-libs/glib:2
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/gst-plugins-base:1.0[X]
	media-libs/gstreamer:1.0
	media-libs/libglvnd
	media-libs/mesa
	net-libs/webkit-gtk:4.1
	sys-apps/dbus
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libdrm
	x11-libs/libX11
	x11-libs/pango
"
BDEPEND="dev-util/patchelf"

QA_PREBUILT="*"

src_unpack() {
	cp "${DISTDIR}/${P}.AppImage" "${WORKDIR}/" || die
	chmod +x "${WORKDIR}/${P}.AppImage" || die
	"${WORKDIR}/${P}.AppImage" --appimage-extract || die "Failed to extract AppImage"
	rm "${WORKDIR}/${P}.AppImage" || die
	mv squashfs-root "${MY_PN}" || die
}

src_install() {
	patchelf --set-rpath '$ORIGIN' "${S}/${MY_PN}/bin/bambu-studio" || die

	insinto /opt/${PN}
	doins -r "${S}/${MY_PN}"/*

	fperms +x /opt/${PN}/AppRun /opt/${PN}/bin/bambu-studio
	find "${ED}/opt/${PN}/bin" -name "*.so*" -exec chmod +x {} + || die

	newicon -s 192 "${S}/${MY_PN}/BambuStudio.png" BambuStudio.png
	make_desktop_entry "bambu-studio %U" "BambuStudio" "BambuStudio" \
		"Graphics;3DGraphics;Engineering;" \
		"MimeType=model/stl;model/3mf;application/vnd.ms-3mfdocument;application/prs.wavefront-obj;application/x-amf;x-scheme-handler/bambustudio;x-scheme-handler/bambustudioopen;\nStartupWMClass=bambu-studio"
	make_wrapper bambu-studio "/opt/${PN}/AppRun"
}
