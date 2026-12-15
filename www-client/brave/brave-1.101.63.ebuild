# Copyright 2026 Stllok <osustllok@gmail.com>
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} )

CHROMIUM_LANGS="af am ar az bg bn bs ca cs da de el en-GB en-US es es-419 et fa fi fil fr
	gu he hi hr hu id it ja ka kk km kn ko lo lt lv mk ml mn mr ms my nb nl pl pt-BR pt-PT
	ro ru si sk sl sq sr-Latn sr sv sw ta te th tr uk ur uz vi zh-CN zh-TW"

inherit check-reqs chromium-2 desktop flag-o-matic ninja-utils \
	optfeature pax-utils python-any-r1 readme.gentoo-r1 toolchain-funcs xdg

PNPM_PV="11.28.11"

DESCRIPTION="Web browser that blocks ads and trackers by default"
HOMEPAGE="https://brave.com/ https://github.com/brave/brave-core"
SRC_URI="
	https://github.com/brave/brave-core/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://registry.npmjs.org/pnpm/-/pnpm-${PNPM_PV}.tgz
"

BRAVE_ROOT="${WORKDIR}/brave-browser"
BRAVE_SRC="${BRAVE_ROOT}/src"
S="${BRAVE_SRC}/brave"

LICENSE="MPL-2.0 BSD"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

IUSE="
	+X cups custom-cflags debug hangouts kerberos lto +official
	+proprietary-codecs pulseaudio qt6 +screencast selinux +suid +vaapi
	wayland +widevine
	+ai-chat +brave-news +brave-rewards +brave-talk +brave-wallet
	+playlist +speedreader +tor +wayback-machine +web-discovery
"

REQUIRED_USE="
	|| ( X wayland )
	debug? ( !official !lto )
"

# Upstream brave-core builds against a pinned Chromium checkout, DEPS, and
# locked pnpm dependencies without publishing an offline source bundle.
RESTRICT="mirror network-sandbox test"

CHECKREQS_DISK_BUILD="80G"
CHECKREQS_MEMORY="8G"

COMMON_DEPEND="
	!www-client/brave-bin
	>=app-accessibility/at-spi2-core-2.46.0:2
	app-misc/ca-certificates
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/libffi:=
	dev-libs/nspr
	>=dev-libs/nss-3.26
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/freetype
	media-libs/mesa[gbm(+)]
	net-misc/curl
	sys-apps/dbus
	sys-apps/pciutils
	sys-libs/libcap
	virtual/libudev
	virtual/zlib:=
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X?,wayland?]
	x11-libs/libdrm
	x11-libs/libxkbcommon
	x11-libs/libxshmfence
	x11-libs/pango
	X? (
		>=x11-libs/libX11-1.5.0
		x11-libs/libXcomposite
		x11-libs/libXdamage
		x11-libs/libXext
		x11-libs/libXfixes
		x11-libs/libXrandr
		x11-libs/libXtst
		x11-libs/libxcb
	)
	cups? ( net-print/cups )
	kerberos? ( app-crypt/mit-krb5 )
	pulseaudio? (
		|| (
			media-libs/libpulse
			media-sound/apulse
		)
	)
	qt6? ( dev-qt/qtbase:6[gui,widgets] )
	screencast? ( media-video/pipewire:= )
	vaapi? ( media-libs/libva:= )
	wayland? ( dev-libs/wayland )
"

DEPEND="
	${COMMON_DEPEND}
	X? ( x11-base/xorg-proto )
"

RDEPEND="
	${COMMON_DEPEND}
	media-fonts/liberation-fonts
	x11-misc/xdg-utils
	selinux? ( sec-policy/selinux-chromium )
"

BDEPEND="
	${PYTHON_DEPS}
	app-arch/bzip2
	app-arch/unzip
	app-arch/xz-utils
	dev-build/gn
	dev-build/ninja
	dev-util/gperf
	>=dev-vcs/git-2.41
	>=net-libs/nodejs-26.13.1[npm,ssl]
	virtual/pkgconfig
"

BRAVE_HOME="opt/brave.com/brave"

brave_arch() {
	if use arm64; then
		echo "arm64"
	else
		echo "x64"
	fi
}

brave_gn_bool() {
	usex "$1" true false
}

brave_setup_env() {
	local arch
	arch="$(brave_arch)"

	export HOME="${WORKDIR}"
	export XDG_CACHE_HOME="${WORKDIR}/.cache"
	export VPYTHON_VIRTUALENV_ROOT="${WORKDIR}/.vpython"
	export GSUTIL_ENABLE_LUCI_AUTH=0
	export DEPOT_TOOLS_UPDATE=0
	export PYTHONUNBUFFERED=1
	export TARGET_ARCH="${arch}"
	export RUSTUP_HOME="${BRAVE_SRC}/third_party/rust-toolchain"

	# Mirror PATH and PYTHONPATH setup from brave-core build/commands/lib/config.ts.
	export PATH="${WORKDIR}/package/bin:${S}/vendor/depot_tools:${S}/vendor/depot_tools/python-bin:${BRAVE_SRC}/third_party/rust-toolchain/bin:${PATH}"
	export PYTHONPATH="${S}/script:${BRAVE_SRC}/tools/grit/grit/extern:${S}/vendor/requests:${BRAVE_SRC}/build${PYTHONPATH:+:${PYTHONPATH}}"
}

pkg_pretend() {
	use amd64 || use arm64 || die "${PN} only supports amd64 and arm64."
	check-reqs_pkg_pretend
}

pkg_setup() {
	check-reqs_pkg_setup
	python-any-r1_pkg_setup
	EBUILD_DEATH_HOOKS+=" chromium_pkg_die"

	if [[ -e /usr/src/linux ]]; then
		chromium_suid_sandbox_check_kernel_config
	fi
}

src_unpack() {
	mkdir -p "${BRAVE_SRC}" || die
	unpack "${P}.tar.gz" "pnpm-${PNPM_PV}.tgz"
	mv "${WORKDIR}/brave-core-${PV}" "${S}" || die
}

src_prepare() {
	default

	# Make bootstrapped pnpm invocable by name.
	chmod +x "${WORKDIR}/package/bin/pnpm.cjs" || die
	ln -sf pnpm.cjs "${WORKDIR}/package/bin/pnpm" || die

	# gclient expects src/brave to be a git repository even when unmanaged.
	if [[ ! -d "${S}/.git" ]]; then
		git -C "${S}" init -q || die
		git -C "${S}" config user.name "Gentoo Portage" || die
		git -C "${S}" config user.email "portage@localhost" || die
		git -C "${S}" add -A || die
		git -C "${S}" commit -qm "brave-core ${PV}" || die
	fi
}

src_configure() {
	brave_setup_env

	local arch
	arch="$(brave_arch)"

	# Install locked JS build dependencies for brave-core scripts and WebUI bundles.
	node "${WORKDIR}/package/bin/pnpm.cjs" install \
		--frozen-lockfile \
		--store-dir "${WORKDIR}/pnpm-store" || die

	# Sync pinned Chromium tree + Brave DEPS, apply Brave patches, and run hooks.
	node ./build/commands/scripts/sync.ts \
		--init \
		--no-history \
		--target_os=linux \
		--target_arch="${arch}" || die

	# Touch chromium_src overrides and copy Brave branding assets into src/.
	node ./build/commands/scripts/build.ts Release \
		--prepare_only \
		--target_os=linux \
		--target_arch="${arch}" \
		--channel=release || die

	# Forward user flags via Brave's default compiler config only when opted in.
	if use custom-cflags; then
		strip-unsupported-flags
		local flag gn_cflags="" gn_cxxflags=""
		for flag in ${CFLAGS}; do
			gn_cflags+="\"${flag}\", "
		done
		for flag in ${CXXFLAGS}; do
			gn_cxxflags+="\"${flag}\", "
		done
		cat >> "${S}/build/BUILD.gn" <<-EOF || die

			config("gentoo_custom_cflags") {
			  cflags_c = [ ${gn_cflags} ]
			  cflags_cc = [ ${gn_cxxflags} ]
			}
		EOF
		sed -i \
			's|":brave_chromium_src_support"|&, ":gentoo_custom_cflags"|' \
			"${S}/build/BUILD.gn" || die
	fi

	local out_dir="${BRAVE_SRC}/out/Release"
	mkdir -p "${out_dir}" || die

	# Build args combine Brave's upstream Linux desktop defaults with Gentoo USE flags.
	cat > "${out_dir}/args.gn" <<-EOF || die
		import("//brave/build/args/brave_defaults.gni")
		import("//brave/build/args/blink_platform_defaults.gni")
		import("//brave/build/args/branding_defaults.gni")
		import("//brave/build/args/desktop_defaults.gni")

		# Target & packaging configuration
		target_os = "linux"
		target_cpu = "${arch}"
		brave_channel = ""
		is_component_build = false
		is_debug = $(brave_gn_bool debug)
		is_official_build = $(brave_gn_bool official)
		dcheck_always_on = $(brave_gn_bool debug)
		symbol_level = $(usex debug 1 0)
		blink_symbol_level = $(usex debug 1 0)
		chrome_pgo_phase = 0
		use_thin_lto = $(brave_gn_bool lto)
		thin_lto_enable_optimizations = $(brave_gn_bool lto)
		use_remoteexec = false
		use_sysroot = false
		skip_signing = true
		should_generate_symbols = false
		enable_updater = false
		enable_update_notifications = false
		enable_cdm_host_verification = false

		# Display & desktop integration
		ozone_platform_x11 = $(brave_gn_bool X)
		ozone_platform_wayland = $(brave_gn_bool wayland)
		ozone_platform = "$(usex wayland wayland x11)"
		use_cups = $(brave_gn_bool cups)
		use_kerberos = $(brave_gn_bool kerberos)
		use_pulseaudio = $(brave_gn_bool pulseaudio)
		link_pulseaudio = $(brave_gn_bool pulseaudio)
		use_qt6 = $(brave_gn_bool qt6)
		rtc_use_pipewire = $(brave_gn_bool screencast)
		rtc_link_pipewire = $(brave_gn_bool screencast)

		# Media & DRM
		proprietary_codecs = $(brave_gn_bool proprietary-codecs)
		ffmpeg_branding = "$(usex proprietary-codecs Chrome Chromium)"
		enable_platform_hevc = $(brave_gn_bool proprietary-codecs)
		enable_hevc_parser_and_hw_decoder = $(brave_gn_bool proprietary-codecs)
		use_vaapi = $(brave_gn_bool vaapi)
		enable_widevine = $(brave_gn_bool widevine)
		enable_hangout_services_extension = $(brave_gn_bool hangouts)

		# Brave features
		enable_ai_chat = $(brave_gn_bool ai-chat)
		enable_brave_news = $(brave_gn_bool brave-news)
		enable_brave_rewards = $(brave_gn_bool brave-rewards)
		enable_brave_ads = $(brave_gn_bool brave-rewards)
		enable_brave_talk = $(brave_gn_bool brave-talk)
		enable_brave_wallet = $(brave_gn_bool brave-wallet)
		enable_playlist = $(brave_gn_bool playlist)
		enable_speedreader = $(brave_gn_bool speedreader)
		enable_tor = $(brave_gn_bool tor)
		enable_brave_wayback_machine = $(brave_gn_bool wayback-machine)
		enable_web_discovery = $(brave_gn_bool web-discovery)
		enable_web_discovery_native = $(brave_gn_bool web-discovery)
	EOF

	if use qt6; then
		local qt6_libexec
		qt6_libexec="$($(tc-getPKG_CONFIG) --variable=libexecdir Qt6Core)" || die
		echo "moc_qt6_path = \"${qt6_libexec}\"" >> "${out_dir}/args.gn" || die
	fi

	cd "${BRAVE_SRC}" || die
	gn gen "${out_dir}" || die
}

src_compile() {
	brave_setup_env
	cd "${BRAVE_SRC}" || die

	local targets=(
		brave
		chrome_crashpad_handler
	)
	use suid && targets+=( brave_sandbox )

	eninja -C "${BRAVE_SRC}/out/Release" "${targets[@]}"
}

src_install() {
	local out_dir="${BRAVE_SRC}/out/Release"
	local dest="/${BRAVE_HOME}"

	exeinto "${dest}"
	doexe "${out_dir}/brave"
	doexe "${out_dir}/chrome_crashpad_handler"
	if use suid; then
		newexe "${out_dir}/brave_sandbox" chrome-sandbox
		fperms 4711 "${dest}/chrome-sandbox"
	fi

	# Install shared libraries (ANGLE, SwiftShader, Vulkan, optional Qt6 shim).
	local shlib
	for shlib in libEGL.so libGLESv2.so libvk_swiftshader.so libvulkan.so.1 libqt6_shim.so; do
		[[ -f "${out_dir}/${shlib}" ]] && doexe "${out_dir}/${shlib}"
	done

	insinto "${dest}"
	local asset
	for asset in \
		brave_100_percent.pak \
		brave_200_percent.pak \
		brave_resources.pak \
		chrome_100_percent.pak \
		chrome_200_percent.pak \
		icudtl.dat \
		resources.pak \
		snapshot_blob.bin \
		v8_context_snapshot.bin \
		vk_swiftshader_icd.json \
		version; do
		[[ -f "${out_dir}/${asset}" ]] && doins "${out_dir}/${asset}"
	done

	local dir
	for dir in MEIPreload WidevineCdm resources; do
		if [[ -d "${out_dir}/${dir}" ]]; then
			doins -r "${out_dir}/${dir}"
		fi
	done

	# Install and prune locale paks according to L10N.
	insinto "${dest}/locales"
	doins "${out_dir}"/locales/*.pak
	pushd "${ED}${dest}/locales" > /dev/null || die
	chromium_remove_language_paks
	popd > /dev/null || die

	# Install Gentoo wrapper script and /usr/bin symlinks.
	exeinto "${dest}"
	newexe "${FILESDIR}/brave-browser.sh" brave-browser
	sed -i "s|@EPREFIX@|${EPREFIX}|g" "${ED}${dest}/brave-browser" || die
	dosym -r "${dest}/brave-browser" /usr/bin/brave-browser
	dosym brave-browser /usr/bin/brave-browser-stable

	# Install icons from brave-core theme assets.
	local size
	for size in 16 32; do
		newicon -s "${size}" "${S}/app/theme/default_100_percent/brave/linux/product_logo_${size}.png" brave-browser.png
	done
	for size in 24 48 64 128 256; do
		newicon -s "${size}" "${S}/app/theme/brave/linux/product_logo_${size}.png" brave-browser.png
	done

	domenu "${FILESDIR}/brave-browser.desktop"
	dodoc "${S}/LICENSE"

	DISABLE_AUTOFORMATTING=yes
	DOC_CONTENTS="$(<"${FILESDIR}/README.gentoo")"
	readme.gentoo_create_doc

	pax-mark m "${ED}${dest}/brave"
}

pkg_postinst() {
	xdg_pkg_postinst
	readme.gentoo_print_elog

	optfeature "storing passwords in GNOME Keyring / Secret Service" app-crypt/libsecret
	optfeature "storing passwords in KDE Wallet" kde-frameworks/kwallet
	optfeature "PipeWire screen sharing on Wayland" media-video/pipewire
	optfeature "VA-API hardware video decoding" media-libs/libva
}
