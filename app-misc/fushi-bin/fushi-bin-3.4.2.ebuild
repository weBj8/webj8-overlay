# Copyright 2026 Stllok <osustllok@gmail.com>
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature xdg

DESCRIPTION="Immersion language-learning suite built with Flutter (prebuilt binary)"
HOMEPAGE="https://github.com/hajisensai/Fushi"
SRC_URI="https://github.com/hajisensai/Fushi/releases/download/v${PV}/fushi-${PV}-linux-x64.tar.gz"
S="${WORKDIR}/fushi-${PV}-linux-x64"

LICENSE="GPL-3 AGPL-3+ MPL-2.0"
SLOT="0"
KEYWORDS="-* ~amd64"
IUSE="lookup-card webview"
RESTRICT="strip"

RDEPEND="
	!app-misc/fushi
	app-accessibility/at-spi2-core:2
	app-crypt/libsecret
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/keybinder:3
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
	media-libs/libepoxy
	media-libs/libpulse
	media-libs/mesa
	media-video/mpv[libmpv]
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libdrm
	x11-libs/pango
	x11-themes/hicolor-icon-theme
	|| ( gnome-extra/zenity kde-apps/kdialog x11-misc/qarma )
	lookup-card? (
		dev-libs/json-glib
		net-libs/libsoup:3.0
		net-libs/webkit-gtk:4.1
	)
	webview? (
		gui-libs/libwpe:1.0
		gui-libs/wpebackend-fdo:1.0
		net-libs/libsoup:3.0
		net-libs/wpewebkit:2.0
	)
"
BDEPEND="dev-util/patchelf"

QA_PREBUILT="
	opt/fushi/fushi
	opt/fushi/fushi-anki-sync
	opt/fushi/fushi_cli
	opt/fushi/fushi_lookup_card
	opt/fushi/lib/*.so
	opt/fushi/lib/*.so.*
	opt/fushi/mihon_bridge/runtime/*
"

src_prepare() {
	default

	# Replace bundled sqlite3 with system libsqlite3.so.0
	rm -f lib/libsqlite3.so || die

	if ! use lookup-card; then
		rm -f fushi_lookup_card || die
	fi

	if ! use webview; then
		rm -f lib/libflutter_inappwebview_linux_wpe.so || die
	fi

	patchelf --set-rpath '$ORIGIN/lib' fushi || die
	if use lookup-card; then
		patchelf --set-rpath '$ORIGIN/lib' fushi_lookup_card || die
	fi

	local lib
	for lib in lib/*.so lib/*.so.*; do
		[[ -f "${lib}" ]] || continue
		patchelf --set-rpath '$ORIGIN' "${lib}" || die
	done
}

src_install() {
	local opt_dir="/opt/fushi"

	dodir "${opt_dir}"
	cp -a data fushi fushi-anki-sync fushi-anki-sync.SOURCE.txt fushi_cli lib mihon_bridge \
		"${ED}${opt_dir}/" || die
	if use lookup-card; then
		cp -a fushi_lookup_card "${ED}${opt_dir}/" || die
		fperms 0755 "${opt_dir}/fushi_lookup_card"
	fi

	fperms 0755 "${opt_dir}/fushi" "${opt_dir}/fushi-anki-sync" "${opt_dir}/fushi_cli"
	chmod 0755 "${ED}${opt_dir}"/lib/*.so "${ED}${opt_dir}"/lib/*.so.* 2>/dev/null || true

	# Link system sqlite3 into bundle lib dir
	dosym -r "/usr/$(get_libdir)/libsqlite3.so.0" "${opt_dir}/lib/libsqlite3.so"

	cat > "${T}/fushi" <<-EOF || die
	#!/bin/sh
	# Match upstream Flatpak: default to X11/XWayland when available to avoid
	# Flutter Linux GTK3 Wayland HiDPI scaling bugs and enable floating overlays.
	if [ -z "\${GDK_BACKEND:-}" ] && [ -n "\${DISPLAY:-}" ]; then
		export GDK_BACKEND=x11
	fi
	export LD_LIBRARY_PATH="${opt_dir}/lib\${LD_LIBRARY_PATH:+:\${LD_LIBRARY_PATH}}"
	exec "${opt_dir}/fushi" "\$@"
	EOF
	dobin "${T}/fushi"

	dosym "${opt_dir}/fushi_cli" /usr/bin/fushi_cli

	newicon data/flutter_assets/assets/meta/icon.png app.fushi.reader.png

	cat > "${T}/app.fushi.reader.desktop" <<-EOF || die
	[Desktop Entry]
	Type=Application
	Name=Fushi
	Comment=Read, watch and mine Japanese
	Exec=fushi %U
	Icon=app.fushi.reader
	Terminal=false
	Categories=Education;Languages;
	MimeType=x-scheme-handler/fushi;application/epub+zip;
	StartupWMClass=app.fushi.reader
	EOF
	domenu "${T}/app.fushi.reader.desktop"
}

pkg_postinst() {
	xdg_pkg_postinst
	optfeature "audio/video transcoding and card media extraction" media-video/ffmpeg
	optfeature "text-to-speech synthesis" app-accessibility/espeak-ng
	elog "Use Portage for Fushi updates; ignore upstream update prompts if present."
	elog "Fushi defaults to X11/XWayland when DISPLAY is set to avoid Flutter GTK3 Wayland HiDPI scaling bugs."
	elog "To force native Wayland (e.g. for Wayland drag-and-drop), launch with: GDK_BACKEND=wayland fushi"
}

pkg_postrm() {
	xdg_pkg_postrm
}
