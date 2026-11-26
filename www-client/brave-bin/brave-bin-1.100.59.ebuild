# Copyright 2026 Stllok <osustllok@gmail.com>
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CHROMIUM_LANGS="af am ar az bg bn bs ca cs da de el en-GB en-US es es-419 et fa fi fil fr
	gu he hi hr hu id it ja ka kk km kn ko lo lt lv mk ml mn mr ms my nb nl pl pt-BR pt-PT
	ro ru si sk sl sq sr-Latn sr sv sw ta te th tr uk ur uz vi zh-CN zh-TW"

inherit chromium-2 desktop optfeature pax-utils unpacker xdg

MY_PN="${PN/-bin}-browser"

DESCRIPTION="Web browser that blocks ads and trackers by default (binary)"
HOMEPAGE="https://brave.com/ https://github.com/brave/brave-browser"
SRC_URI="
	amd64? ( https://github.com/brave/${MY_PN}/releases/download/v${PV}/${MY_PN}_${PV}_amd64.deb )
	arm64? ( https://github.com/brave/${MY_PN}/releases/download/v${PV}/${MY_PN}_${PV}_arm64.deb )
"
S="${WORKDIR}"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
IUSE="qt6 selinux +suid"
RESTRICT="bindist mirror strip"

RDEPEND="
	!www-client/brave
	>=app-accessibility/at-spi2-core-2.46.0:2
	app-misc/ca-certificates
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	>=dev-libs/nss-3.26
	media-fonts/liberation-fonts
	media-libs/alsa-lib
	media-libs/mesa[gbm(+)]
	net-misc/curl
	net-print/cups
	sys-apps/dbus
	sys-libs/glibc
	sys-libs/libcap
	virtual/libudev
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	|| (
		x11-libs/gtk+:3[X]
		gui-libs/gtk:4[X]
	)
	x11-libs/libdrm
	>=x11-libs/libX11-1.5.0
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/libxshmfence
	x11-libs/pango
	x11-misc/xdg-utils
	qt6? ( dev-qt/qtbase:6[gui,widgets] )
	selinux? ( sec-policy/selinux-chromium )
"

QA_PREBUILT="*"
QA_DESKTOP_FILE="usr/share/applications/brave-browser.*\\.desktop"
BRAVE_HOME="opt/brave.com/brave"

pkg_pretend() {
	use amd64 || use arm64 || die "${PN} only supports amd64 and arm64."
}

pkg_setup() {
	[[ -e /usr/src/linux ]] || return
	chromium_suid_sandbox_check_kernel_config
}

src_unpack() {
	:
}

src_install() {
	dodir /
	cd "${ED}" || die
	unpacker

	# Replace deprecated appdata location with metainfo.
	if [[ -d usr/share/appdata ]]; then
		mv usr/share/appdata usr/share/metainfo || die
	fi

	# Portage manages updates; strip Debian apt/cron hooks.
	rm -rf "${BRAVE_HOME}/cron" etc || die

	# Standardize documentation directory and decompress docs/manpages.
	mv "usr/share/doc/${MY_PN}" "usr/share/doc/${PF}" || die
	rm -rf "usr/share/doc/${MY_PN}-stable" || die
	rm -f usr/share/applications/com.brave.Browser.desktop || die

	if [[ -f usr/share/doc/${PF}/changelog.gz ]]; then
		gzip -d "usr/share/doc/${PF}/changelog.gz" || die
	fi
	if [[ -f usr/share/man/man1/${MY_PN}-stable.1.gz ]]; then
		gzip -d "usr/share/man/man1/${MY_PN}-stable.1.gz" || die
	fi
	if [[ -L usr/share/man/man1/brave-browser.1.gz ]]; then
		rm usr/share/man/man1/brave-browser.1.gz || die
		dosym "${MY_PN}-stable.1" /usr/share/man/man1/brave-browser.1
	fi

	# Provide /usr/bin/brave-browser alongside upstream's brave-browser-stable symlink.
	if [[ ! -e usr/bin/${MY_PN} ]]; then
		dosym "${MY_PN}-stable" "/usr/bin/${MY_PN}"
	fi

	# Prune unselected language packs via L10N.
	pushd "${BRAVE_HOME}/locales" > /dev/null || die
	chromium_remove_language_paks
	popd > /dev/null || die

	# Drop unsupported Qt5 shim and optional Qt6 shim.
	rm -f "${BRAVE_HOME}/libqt5_shim.so" || die
	if ! use qt6; then
		rm -f "${BRAVE_HOME}/libqt6_shim.so" || die
	fi

	local logo size
	for logo in "${ED}/${BRAVE_HOME}"/product_logo_*.png; do
		size=${logo##*_}
		size=${size%.*}
		newicon -s "${size}" "${logo}" "${MY_PN}.png"
	done

	pax-mark m "${BRAVE_HOME}/brave"

	if use suid; then
		fperms 4711 "/${BRAVE_HOME}/chrome-sandbox"
	else
		rm -f "${ED}/${BRAVE_HOME}/chrome-sandbox" || die
	fi
}

pkg_postinst() {
	xdg_pkg_postinst

	optfeature "storing passwords in GNOME Keyring / Secret Service" app-crypt/libsecret
	optfeature "storing passwords in KDE Wallet" kde-frameworks/kwallet
	optfeature "PipeWire screen sharing on Wayland" media-video/pipewire
	optfeature "VA-API hardware video decoding" media-libs/libva
}
