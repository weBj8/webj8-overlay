# Copyright 2026 Stllok <osustllok@gmail.com>
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop flag-o-matic multiprocessing optfeature xdg

FLUTTER_PV="3.50.0"

DESCRIPTION="Immersion language-learning suite built with Flutter"
HOMEPAGE="https://github.com/hajisensai/Fushi"
SRC_URI="
	https://github.com/hajisensai/Fushi/archive/refs/tags/v${PV}.tar.gz
		-> ${P}.tar.gz
	https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_PV}-stable.tar.xz
		-> flutter-${FLUTTER_PV}.tar.xz
"
S="${WORKDIR}/Fushi-${PV}"

LICENSE="GPL-3 AGPL-3+ MPL-2.0"
SLOT="0"
KEYWORDS="-* ~amd64"
IUSE="anki-sync lookup-card mihon torrent webview"
RESTRICT="network-sandbox strip"

DEPEND="
	app-accessibility/at-spi2-core:2
	app-arch/libdeflate
	app-arch/zstd:=
	app-crypt/libsecret
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/keybinder:3
	dev-libs/libutf8proc:=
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
	lookup-card? (
		dev-libs/json-glib
		net-libs/libsoup:3.0
		net-libs/webkit-gtk:4.1
	)
	torrent? (
		dev-libs/boost:=
		dev-libs/openssl:=
		net-libs/libtorrent-rasterbar:=
	)
	webview? (
		gui-libs/libwpe:1.0
		gui-libs/wpebackend-fdo:1.0
		net-libs/libsoup:3.0
		net-libs/wpewebkit:2.0
	)
"
RDEPEND="
	${DEPEND}
	!app-misc/fushi-bin
	|| ( gnome-extra/zenity kde-apps/kdialog x11-misc/qarma )
	x11-themes/hicolor-icon-theme
"
BDEPEND="
	app-arch/unzip
	dev-build/cmake
	dev-build/ninja
	dev-lang/python
	dev-libs/wayland-protocols
	dev-util/patchelf
	dev-vcs/git
	llvm-core/clang
	net-misc/curl
	virtual/pkgconfig
	|| ( >=dev-lang/rust-bin-1.95.0 >=dev-lang/rust-1.95.0 )
	anki-sync? ( dev-libs/protobuf )
"

PATCHES=(
	"${FILESDIR}/${P}-disable-update-check.patch"
	"${FILESDIR}/${P}-system-libs.patch"
	"${FILESDIR}/${P}-fontconfig-fcfreetype.patch"
)

QA_PREBUILT="
	opt/fushi/lib/libflutter_linux_gtk.so
	opt/fushi/lib/libonnxruntime.so.1
	opt/fushi/lib/libpdfium.so
	opt/fushi/lib/libwebrtc.so
	opt/fushi/mihon_bridge/runtime/*
"

src_configure() {
	filter-flags \
		-fdevirtualize-at-ltrans \
		-fgraphite-identity \
		-floop-nest-optimize \
		-floop-strip-mine \
		-flto-partition=* \
		-fuse-linker-plugin \
		-Werror=lto-type-mismatch \
		-Werror=odr \
		-Wl,-flto=*
	filter-ldflags \
		-fuse-linker-plugin \
		-Wl,-flto=*
	filter-lto

	export CI=true
	export HOME="${WORKDIR}"
	export FLUTTER_ROOT="${WORKDIR}/flutter"
	export PUB_CACHE="${WORKDIR}/pub-cache"
	export CARGO_HOME="${WORKDIR}/cargo-home"
	export PATH="${FLUTTER_ROOT}/bin:${FLUTTER_ROOT}/bin/cache/dart-sdk/bin:${PATH}"
	unset RUSTC_WRAPPER

	flutter config \
		--enable-linux-desktop \
		--no-analytics || die
	dart --disable-analytics || die

	(
		cd "${S}/fushi" || die
		flutter pub get || die
	)

	bash "${S}/ci/apply-patches.sh" || die
	dart "${S}/fushi/tool/gen_i18n.dart" || die
}

src_compile() {
	export CI=true
	export HOME="${WORKDIR}"
	export FLUTTER_ROOT="${WORKDIR}/flutter"
	export PUB_CACHE="${WORKDIR}/pub-cache"
	export CARGO_HOME="${WORKDIR}/cargo-home"
	export PATH="${FLUTTER_ROOT}/bin:${FLUTTER_ROOT}/bin/cache/dart-sdk/bin:${PATH}"
	unset RUSTC_WRAPPER

	if ! use lookup-card; then
		export FUSHI_DISABLE_LOOKUP_CARD=1
	fi
	if ! use webview; then
		export FUSHI_DISABLE_WPE=1
	fi

	# Upstream crates enable fat LTO + codegen-units=1, which is single-threaded
	# and very slow across 7 crates. Use ThinLTO + parallel codegen units and
	# build the independent crates concurrently while respecting MAKEOPTS.
	export CARGO_PROFILE_RELEASE_LTO="thin"
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS="16"

	local total_jobs=$(makeopts_jobs)
	local crate_jobs=$(( (total_jobs + 3) / 4 ))
	(( crate_jobs < 1 )) && crate_jobs=1
	export CARGO_BUILD_JOBS="${crate_jobs}"

	# Build required native Rust libraries in parallel using system cargo/rustc
	local crate
	local -a pids=() crates=()
	for crate in fushi_compute fushi_web_core fushi_rwkv fushi_music fushi_corpus fushi_p2p; do
		einfo "Building native Rust library: ${crate}"
		bash "${S}/native/${crate}/build_linux_so.sh" &
		pids+=( $! )
		crates+=( "${crate}" )
	done

	einfo "Building native Rust library: fushi_fsrs (release, no raw_sql)"
	FUSHI_FSRS_FEATURES="" bash "${S}/native/fushi_fsrs/build_linux_so.sh" &
	pids+=( $! )
	crates+=( "fushi_fsrs" )

	local i
	for i in "${!pids[@]}"; do
		wait "${pids[i]}" || die "Failed to build ${crates[i]}"
	done

	bash "${S}/native/fushi_fsrs/verify_raw_sql.sh" \
		"${S}/native/fushi_fsrs/prebuilt/linux-x64/libfushi_fsrs.so" absent || die

	# Optional embedded libtorrent FFI built against system net-libs/libtorrent-rasterbar
	if use torrent; then
		einfo "Building native library: fushi_torrent (system libtorrent-rasterbar)"
		cmake -G Ninja \
			-S "${S}/native/fushi_torrent" \
			-B "${S}/native/fushi_torrent/build-linux-x64" \
			-DCMAKE_BUILD_TYPE=Release || die
		cmake --build "${S}/native/fushi_torrent/build-linux-x64" || die
		mkdir -p "${S}/native/fushi_torrent/prebuilt/linux-x64" || die
		cp "${S}/native/fushi_torrent/build-linux-x64/libfushi_torrent_ffi.so" \
			"${S}/native/fushi_torrent/prebuilt/linux-x64/libfushi_torrent_ffi.so" || die
	fi

	# Build Flutter Linux desktop application
	(
		cd "${S}/fushi" || die
		flutter build linux \
			--release \
			--no-pub \
			--build-name "${PV}" \
			--dart-define="FUSHI_BUILD_VERSION=${PV}" || die
	)

	local bundle="${S}/fushi/build/linux/x64/release/bundle"

	# Build fushi_cli companion binary
	einfo "Building fushi_cli"
	dart compile exe "${S}/packages/fushi_cli/bin/fushi_cli.dart" \
		-o "${bundle}/fushi_cli" || die

	# Optional fushi-anki-sync helper
	if use anki-sync; then
		einfo "Building fushi-anki-sync"
		FUSHI_SOURCE_COMMIT="v${PV}" \
			bash "${S}/native/fushi_anki_sync/build.sh" --install-dir "${bundle}" || die
	fi

	# Optional Mihon extension bridge runtime
	if use mihon; then
		einfo "Building mihon_bridge runtime"
		FUSHI_VENDORED_GROUPS="mihon" python3 "${S}/tool/vendored_binaries.py" fetch || die
		bash "${S}/tool/mihon/build_desktop_runtime.sh" "${bundle}/mihon_bridge" || die
	fi
}

src_install() {
	local bundle="${S}/fushi/build/linux/x64/release/bundle"
	local opt_dir="/opt/fushi"

	dodir "${opt_dir}"
	cp -a "${bundle}"/. "${ED}${opt_dir}/" || die
	fperms 0755 "${opt_dir}/fushi" "${opt_dir}/fushi_cli"
	if use lookup-card && [[ -f "${ED}${opt_dir}/fushi_lookup_card" ]]; then
		fperms 0755 "${opt_dir}/fushi_lookup_card"
	fi
	if use anki-sync && [[ -f "${ED}${opt_dir}/fushi-anki-sync" ]]; then
		fperms 0755 "${opt_dir}/fushi-anki-sync"
	fi

	# Replace bundled sqlite3 with system libsqlite3.so.0 if present
	if [[ -f "${ED}${opt_dir}/lib/libsqlite3.so" ]]; then
		rm -f "${ED}${opt_dir}/lib/libsqlite3.so" || die
		dosym -r "/usr/$(get_libdir)/libsqlite3.so.0" "${opt_dir}/lib/libsqlite3.so"
	fi

	patchelf --set-rpath '$ORIGIN/lib' "${ED}${opt_dir}/fushi" || die
	if use lookup-card && [[ -f "${ED}${opt_dir}/fushi_lookup_card" ]]; then
		patchelf --set-rpath '$ORIGIN/lib' "${ED}${opt_dir}/fushi_lookup_card" || die
	fi

	local lib
	for lib in "${ED}${opt_dir}"/lib/*.so "${ED}${opt_dir}"/lib/*.so.*; do
		[[ -f "${lib}" && ! -L "${lib}" ]] || continue
		chmod 0755 "${lib}" || die
		patchelf --set-rpath '$ORIGIN' "${lib}" || die
	done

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

	newicon "${S}/fushi/assets/meta/icon.png" app.fushi.reader.png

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
	elog "Upstream update checks have been disabled; use Portage for Fushi updates."
	elog "Fushi defaults to X11/XWayland when DISPLAY is set to avoid Flutter GTK3 Wayland HiDPI scaling bugs."
	elog "To force native Wayland (e.g. for Wayland drag-and-drop), launch with: GDK_BACKEND=wayland fushi"
}

pkg_postrm() {
	xdg_pkg_postrm
}
