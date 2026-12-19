# Copyright 2022-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LLVM_COMPAT=( 22 23 )
PYTHON_COMPAT=( python3_{11..15} )
inherit edo flag-o-matic llvm-r2 optfeature python-any-r1 wine

WINE_GECKO=2.47.4
WINE_MONO=11.3.0
WINE_COMMIT="c8cb72863a2413b76c292ed9f2bd79cfcd1ecb32"
STAGING_COMMIT="dc3d298800f5e78ab6f44b0ab8c2f1da93473216"
# WineBuilder wine-osu-staging-12.0-1 / winello-v12.0-1.
OSU_PATCHES_COMMIT="f40c48c5abb50cbb0b14e5882891a0dd160007cd"
WINE_P="wine-${WINE_COMMIT}"
STAGING_P="wine-staging-${STAGING_COMMIT}"
OSU_PATCHES_P="wine-osu-patches-${OSU_PATCHES_COMMIT}"

DESCRIPTION="Free implementation of Windows(tm) on Unix, with Wine-Staging patchset"
HOMEPAGE="
	https://wiki.winehq.org/Wine-Staging
	https://gitlab.winehq.org/wine/wine-staging/
	https://github.com/NelloKudo/WineBuilder
	https://github.com/whrvt/wine-osu-patches
"
SRC_URI="
	https://github.com/wine-mirror/wine/archive/${WINE_COMMIT}.tar.gz -> ${P}-${WINE_COMMIT}.tar.gz
	https://github.com/wine-staging/wine-staging/archive/${STAGING_COMMIT}.tar.gz -> ${P}-${STAGING_COMMIT}-staging.tar.gz
	https://github.com/whrvt/wine-osu-patches/archive/${OSU_PATCHES_COMMIT}.tar.gz
		-> ${P}-${OSU_PATCHES_COMMIT}-patch.tar.gz
	https://raw.githubusercontent.com/KhronosGroup/Vulkan-Docs/v1.4.370/xml/vk.xml -> ${P}-vk.xml
	https://raw.githubusercontent.com/KhronosGroup/Vulkan-Docs/v1.4.370/xml/video.xml -> ${P}-video.xml
"
S=${WORKDIR}/${WINE_P}

LICENSE="
	LGPL-2.1+
	BSD BSD-2 IJG MIT OPENLDAP ZLIB gsm libpng2 libtiff
	|| ( WTFPL-2 public-domain )
"
SLOT="${PV}"
KEYWORDS="-* ~amd64 ~x86"
IUSE="
	+X +alsa bluetooth cups dbus dos +ffmpeg
	+fontconfig +gecko gphoto2 +gstreamer kerberos +lto +mono netapi
	nls odbc opencl +opengl pcap perl pipewire +polly +pulseaudio samba scanner
	+sdl selinux smartcard +ssl +truetype +udev usb v4l
	+vulkan +wayland +xinerama
"
REQUIRED_USE="
	X? ( truetype )
	bluetooth? ( dbus )
	opengl? ( || ( X wayland ) )
"

# tests are non-trivial to run, can hang easily, don't play well with
# sandbox, and several need real opengl/vulkan or network access
RESTRICT="test"

# `grep WINE_CHECK_SONAME configure.ac` + if not directly linked
WINE_DLOPEN_DEPEND="
	X? (
		x11-libs/libXcomposite[${WINE_USEDEP}]
		x11-libs/libXcursor[${WINE_USEDEP}]
		x11-libs/libXfixes[${WINE_USEDEP}]
		x11-libs/libXi[${WINE_USEDEP}]
		x11-libs/libXrandr[${WINE_USEDEP}]
		x11-libs/libXrender[${WINE_USEDEP}]
		x11-libs/libXxf86vm[${WINE_USEDEP}]
		xinerama? ( x11-libs/libXinerama[${WINE_USEDEP}] )
	)
	cups? ( net-print/cups[${WINE_USEDEP}] )
	dbus? ( sys-apps/dbus[${WINE_USEDEP}] )
	fontconfig? ( media-libs/fontconfig[${WINE_USEDEP}] )
	kerberos? ( virtual/krb5[${WINE_USEDEP}] )
	netapi? ( net-fs/samba[${WINE_USEDEP}] )
	odbc? ( dev-db/unixODBC[${WINE_USEDEP}] )
	opengl? ( media-libs/libglvnd[X?,${WINE_USEDEP}] )
	sdl? ( media-libs/libsdl2[haptic,joystick,${WINE_USEDEP}] )
	ssl? ( net-libs/gnutls:=[${WINE_USEDEP}] )
	truetype? ( media-libs/freetype[${WINE_USEDEP}] )
	v4l? ( media-libs/libv4l[${WINE_USEDEP}] )
	vulkan? ( media-libs/vulkan-loader[X?,wayland?,${WINE_USEDEP}] )
"
WINE_COMMON_DEPEND="
	${WINE_DLOPEN_DEPEND}
	X? (
		x11-libs/libX11[${WINE_USEDEP}]
		x11-libs/libXext[${WINE_USEDEP}]
	)
	alsa? ( media-libs/alsa-lib[${WINE_USEDEP}] )
	ffmpeg? ( media-video/ffmpeg:=[${WINE_USEDEP}] )
	gphoto2? ( media-libs/libgphoto2:=[${WINE_USEDEP}] )
	gstreamer? (
		dev-libs/glib:2[${WINE_USEDEP}]
		media-libs/gst-plugins-base:1.0[${WINE_USEDEP}]
		media-libs/gstreamer:1.0[${WINE_USEDEP}]
	)
	opencl? ( virtual/opencl[${WINE_USEDEP}] )
	pcap? ( net-libs/libpcap[${WINE_USEDEP}] )
	pipewire? ( media-video/pipewire:=[${WINE_USEDEP}] )
	pulseaudio? ( media-libs/libpulse[${WINE_USEDEP}] )
	scanner? ( media-gfx/sane-backends[${WINE_USEDEP}] )
	smartcard? ( sys-apps/pcsc-lite[${WINE_USEDEP}] )
	udev? ( virtual/libudev:=[${WINE_USEDEP}] )
	usb? ( dev-libs/libusb:1[${WINE_USEDEP}] )
	wayland? (
		dev-libs/wayland[${WINE_USEDEP}]
		>=x11-libs/libxkbcommon-1.6.0[${WINE_USEDEP}]
	)
"
RDEPEND="
	${WINE_COMMON_DEPEND}
	app-emulation/wine-desktop-common
	dos? (
		|| (
			games-emulation/dosbox
			games-emulation/dosbox-staging
		)
	)
	gecko? (
		app-emulation/wine-gecko:${WINE_GECKO}[${WINE_USEDEP}]
		wow64? ( app-emulation/wine-gecko[abi_x86_32] )
	)
	gstreamer? ( media-plugins/gst-plugins-meta:1.0[${WINE_USEDEP}] )
	mono? ( app-emulation/wine-mono:${WINE_MONO} )
	perl? (
		dev-lang/perl
		dev-perl/XML-LibXML
	)
	samba? ( net-fs/samba[winbind] )
	selinux? ( sec-policy/selinux-wine )
"
DEPEND="
	${WINE_COMMON_DEPEND}
	>=sys-kernel/linux-headers-6.14
	X? ( x11-base/xorg-proto )
	bluetooth? ( net-wireless/bluez )
	opencl? ( dev-util/opencl-headers )
"
# gitapply.sh "can" work without git but that is hardly tested
# and known failing with some versions, so force real git
BDEPEND="
	${PYTHON_DEPS}
	$(llvm_gen_dep '
		llvm-core/clang:${LLVM_SLOT}=
		llvm-core/lld:${LLVM_SLOT}=
		llvm-core/llvm:${LLVM_SLOT}=
		polly? ( llvm-core/polly:${LLVM_SLOT}= )
	')
	dev-vcs/git
	sys-devel/bison
	sys-devel/flex
	virtual/pkgconfig
	amd64? ( dev-lang/nasm )
	nls? ( sys-devel/gettext )
	wayland? ( dev-util/wayland-scanner )
	x86? ( dev-lang/nasm )
"

QA_CONFIG_IMPL_DECL_SKIP=(
	__clear_cache # unused on amd64+x86 (bug #900334)
	res_getservers # false positive
)
QA_TEXTRELS="usr/lib/*/wine/i386-unix/*.so" # uses -fno-PIC -Wl,-z,notext
# intentionally ignored: https://gitlab.winehq.org/wine/wine/-/commit/433c2f8c06
QA_FLAGS_IGNORED="usr/lib/.*/wine/.*-unix/wine-preloader"

PATCHES=(
	"${FILESDIR}"/${PN}-7.17-noexecstack.patch
	"${FILESDIR}"/${PN}-8.13-rpath.patch
	"${FILESDIR}"/${PN}-11.12-clang-full-lto.patch
)

pkg_pretend() {
	wine_pkg_pretend

	if [[ ${MERGE_TYPE} != binary ]] && use mingw; then
		ewarn "${CATEGORY}/${PN} always builds PE modules with Clang (--with-mingw=clang)."
		ewarn "Set '${CATEGORY}/${PN} -mingw' in package.use to skip pulling dev-util/mingw64-toolchain."
	fi
}

pkg_setup() {
	python-any-r1_pkg_setup
	llvm-r2_pkg_setup

	local llvm_bin
	llvm_bin=$(get_llvm_prefix -b)/bin
	export CC=${llvm_bin}/clang
	export CXX=${llvm_bin}/clang++
	export AR=${llvm_bin}/llvm-ar
	export NM=${llvm_bin}/llvm-nm
	export RANLIB=${llvm_bin}/llvm-ranlib
}

src_prepare() {
	local patch_root=${WORKDIR}/${OSU_PATCHES_P}
	local patchinstallargs=(
		--all
		--no-autoconf
		${MY_WINE_STAGING_CONF}
	)

	edo "${PYTHON}" "../${STAGING_P}/staging/patchinstall.py" "${patchinstallargs[@]}"

	local patchlist patch
	mapfile -d '' -t patchlist < <(
		find "${patch_root}" -type f -name '*.patch' -print0 | LC_ALL=C sort -z -f
	) || die
	[[ ${#patchlist[@]} -eq 260 ]] ||
		die "Expected 260 osu! patches, found ${#patchlist[@]}"
	for patch in "${patchlist[@]}"; do
		eapply --ignore-whitespace -Np1 "${patch}"
	done

	edo "${PYTHON}" dlls/winevulkan/make_vulkan \
		--xml "${DISTDIR}/${P}-vk.xml" \
		--video-xml "${DISTDIR}/${P}-video.xml"

	# The external patch stack may add spec changes not covered by the eclass.
	if [[ -e tools/make_specfiles ]]; then
		tools/make_specfiles || die
	fi

	wine_src_prepare
}

src_configure() {
	local common_cflags="-O3 -pipe -march=native -mtune=native -mfpmath=sse"
	common_cflags+=" -fno-strict-aliasing -fwrapv -fno-semantic-interposition"
	common_cflags+=" -mtls-dialect=gnu2 -ffunction-sections -fdata-sections"
	common_cflags+=" -DNDEBUG -D_NDEBUG -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0"
	common_cflags+=" -D_TIME_BITS=64 -D_FILE_OFFSET_BITS=64"

	local polly_flags=""
	if use polly; then
		local polly_lib
		polly_lib=$(get_llvm_prefix -b)/$(get_libdir)/LLVMPolly.so
		[[ -r ${polly_lib} ]] || die "Polly plugin not found: ${polly_lib}"
		# Wrap -mllvm with -Xclang so cc1as ignores Polly options when assembling .S files.
		polly_flags=" -fpass-plugin=${polly_lib} -Xclang -mllvm -Xclang -polly"
		polly_flags+=" -Xclang -mllvm -Xclang -polly-vectorizer=stripmine"
	fi

	local native_cflags="${common_cflags}${polly_flags}"
	local native_ldflags="-fuse-ld=lld -Wl,-O2,--sort-common,--as-needed,--gc-sections,--hash-style=gnu"
	if use lto; then
		native_cflags+=" -flto=full -D__LLD_LTO__"
		native_ldflags+=" -flto=full -Wl,--lto-whole-program-visibility"
	fi
	local native_cxxflags=${native_cflags}

	local cross_cflags="-O3 -pipe -march=native -mtune=native -mfpmath=sse"
	cross_cflags+=" -fno-strict-aliasing -fwrapv -ffunction-sections -fdata-sections"
	cross_cflags+=" -DNDEBUG -D_NDEBUG -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0"
	cross_cflags+=${polly_flags}
	local cross_cxxflags=${cross_cflags}
	local cross_ldflags="-Wl,/FILEALIGN:4096,/OPT:REF,/OPT:ICF,/HIGHENTROPYVA:NO"

	test-flag-CC ${native_cflags} || die "Clang does not accept native C flags"
	test-flag-CXX ${native_cxxflags} || die "Clang does not accept native C++ flags"
	( LDFLAGS=${native_ldflags}; test-flag-CCLD ${native_cflags} ${native_ldflags} ) ||
		die "Clang/LLD cannot link with native flags"
	(
		CC="${CC} -target x86_64-windows --no-default-config"
		CXX="${CXX} -target x86_64-windows --no-default-config"
		test-flag-CC ${cross_cflags} || die "Clang does not accept PE C flags"
		test-flag-CXX ${cross_cxxflags} || die "Clang does not accept PE C++ flags"
	)

	local wineconfargs=(
		$(use_enable gecko mshtml)
		$(use_enable mono mscoree)
		--disable-tests

		$(use_with X x)
		$(use_with alsa)
		--without-capi #977907
		$(use_with cups)
		$(use_with dbus)
		$(use_with ffmpeg)
		$(use_with fontconfig)
		$(use_with gphoto2 gphoto)
		$(use_with gstreamer)
		--without-hwloc # currently only used on FreeBSD
		$(use_with kerberos gssapi)
		$(use_with kerberos krb5)
		$(use_with netapi)
		$(use_with nls gettext)
		$(use_with opencl)
		$(use_with opengl)
		--without-oss # media-sound/oss is not packaged (OSSv4)
		$(use_with pcap)
		$(use_with pipewire)
		$(use_with pulseaudio pulse)
		$(use_with scanner sane)
		$(use_with sdl)
		$(use_with smartcard pcsclite)
		$(use_with ssl gnutls)
		$(use_with truetype freetype)
		$(use_with udev)
		$(use_with usb)
		$(use_with v4l v4l2)
		$(use_with vulkan)
		$(use_with wayland)
		$(use_with xinerama)

		$(usev !bluetooth '
			ac_cv_header_bluetooth_bluetooth_h=no
			ac_cv_header_bluetooth_rfcomm_h=no
		')
		$(usev !odbc ac_cv_lib_soname_odbc=)

		# Force Clang PE compilation regardless of wine.eclass's +mingw default.
		--with-mingw=clang
		ac_cv_prog_x86_64_CC="${CC}"
		ac_cv_prog_x86_64_CXX="${CXX}"
		ac_cv_prog_i386_CC="${CC}"
		ac_cv_prog_i386_CXX="${CXX}"
		ac_cv_prog_aarch64_CC="${CC}"
		ac_cv_prog_aarch64_CXX="${CXX}"
		ac_cv_prog_arm64ec_CC="${CC}"
		ac_cv_prog_arm64ec_CXX="${CXX}"

		"CFLAGS=${native_cflags}"
		"CXXFLAGS=${native_cxxflags}"
		"LDFLAGS=${native_ldflags}"
		"x86_64_CFLAGS=${cross_cflags}"
		"x86_64_CXXFLAGS=${cross_cxxflags}"
		"x86_64_LDFLAGS=${cross_ldflags}"
		"i386_CFLAGS=${cross_cflags}"
		"i386_CXXFLAGS=${cross_cxxflags}"
		"i386_LDFLAGS=${cross_ldflags}"
	)

	wine_src_configure
}

src_compile() {
	if use lto; then
		# Compile host build tools without LTO/Polly to cut build time.
		local tools_flags=(
			CFLAGS="-O1 -pipe -fno-lto"
			CXXFLAGS="-O1 -pipe -fno-lto"
			LDFLAGS="-fuse-ld=lld -fno-lto"
		)
		if use abi_x86_64 && use abi_x86_32 && use !wow64; then
			emake -C ../build64 tools "${tools_flags[@]}"
		else
			emake tools "${tools_flags[@]}"
		fi
	fi

	wine_src_compile
}

src_install() {
	use perl || local WINE_SKIP_INSTALL=(
		${WINE_DATADIR}/man/man1/wine{dump,maker}.1
		${WINE_PREFIX}/bin/{function_grep.pl,wine{dump,maker}}
	)

	if use mingw && use strip; then
		# wine.eclass runs mingw32-strip when USE=mingw, which breaks lld-link PE files and .a archives.
		local llvm_strip=$(get_llvm_prefix -b)/bin/llvm-strip
		local shim_dir=${T}/pe-strip
		local shim=${shim_dir}/$(usex arm64 aarch64 $(usex abi_x86_64 x86_64 i686)-w64-mingw32-strip)
		mkdir -p "${shim_dir}" || die
		cat > "${shim}" <<-EOF || die
			#!/usr/bin/env bash
			set -euo pipefail
			targets=()
			for arg in "\$@"; do
				case \${arg} in
					--strip-unneeded|*.a) ;;
					*) targets+=("\${arg}") ;;
				esac
			done
			(( \${#targets[@]} )) && exec "${llvm_strip}" --strip-unneeded "\${targets[@]}"
			exit 0
		EOF
		chmod +x "${shim}" || die
		PATH="${shim_dir}:${PATH}" wine_src_install
	else
		wine_src_install
	fi

	dodoc ANNOUNCE* AUTHORS README* documentation/README*
}

pkg_postinst() {
	wine_pkg_postinst

	optfeature "/dev/hidraw* access used for *some* controllers (e.g. DualShock4)" \
		games-util/game-device-udev-rules
}
