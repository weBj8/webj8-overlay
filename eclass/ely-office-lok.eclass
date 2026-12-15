# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: ely-office-lok.eclass
# @MAINTAINER:
# osustllok@gmail.com
# @SUPPORTED_EAPIS: 8
# @BLURB: ElyOffice's patched headless LibreOfficeKit
# @DESCRIPTION:
# Builds the upstream-pinned LibreOffice core and private engine libraries.

case ${EAPI} in
	8) ;;
	*) die "Unsupported EAPI ${EAPI}" ;;
esac

PYTHON_COMPAT=( python3_{11..15} )
inherit flag-o-matic python-any-r1 toolchain-funcs

_ELY_LO_REV="8221e31b3ac356a1623c672912a3d2b492f7e3d1"
SRC_URI="https://github.com/LibreOffice/core/archive/${_ELY_LO_REV}.tar.gz -> ely-libreoffice-${_ELY_LO_REV}.tar.gz
	https://dev-www.libreoffice.org/src/libabw-0.1.4.tar.xz
	https://dev-www.libreoffice.org/src/libxml2-2.14.6.tar.xz
	https://dev-www.libreoffice.org/src/libxslt-1.1.45.tar.xz
	https://dev-www.libreoffice.org/src/afdko-4.0.3.tar.gz
	https://dev-www.libreoffice.org/extern/f543e6e2d7275557a839a164941c0a86e5f2c3f2a0042bfc434c88c6dde9e140-opens___.ttf
	https://dev-www.libreoffice.org/src/antlr4-cpp-runtime-4.13.2-source.zip
	https://dev-www.libreoffice.org/src/phc-winner-argon2-20190702.tar.gz
	https://dev-www.libreoffice.org/src/boost_1_89_0.tar.xz
	https://dev-www.libreoffice.org/src/box2d-2.4.1.tar.gz
	https://dev-www.libreoffice.org/src/cairo-1.18.4.tar.xz
	https://dev-www.libreoffice.org/src/pixman-0.46.4.tar.xz
	https://dev-www.libreoffice.org/src/libcdr-0.1.9.tar.xz
	https://dev-www.libreoffice.org/src/48d647fbd8ef8889e5a7f422c1bfda94-clucene-core-2.3.3.4.tar.gz
	https://dev-www.libreoffice.org/src/dragonbox-1.1.3.tar.gz
	https://dev-www.libreoffice.org/src/fast_float-8.2.2.tar.gz
	https://dev-www.libreoffice.org/src/libcmis-0.6.3.tar.xz
	https://dev-www.libreoffice.org/src/cppunit-1.15.1.tar.gz
	https://dev-www.libreoffice.org/src/libe-book-0.1.4.tar.xz
	https://dev-www.libreoffice.org/src/libepubgen-0.1.1.tar.xz
	https://dev-www.libreoffice.org/src/libetonyek-0.1.13.tar.xz
	https://dev-www.libreoffice.org/src/libfreehand-0.1.3.tar.xz
	https://dev-www.libreoffice.org/src/frozen-1.2.0.tar.gz
	https://dev-www.libreoffice.org/src/glm-1.0.3.zip
	https://dev-www.libreoffice.org/src/gpgme-1.24.3.tar.bz2
	https://dev-www.libreoffice.org/src/graphite2-minimal-1.3.15.tgz
	https://dev-www.libreoffice.org/src/harfbuzz-12.3.2.tar.xz
	https://dev-www.libreoffice.org/src/hunspell-1.7.3.tar.gz
	https://dev-www.libreoffice.org/src/442b985e604f8143a5a0e7bacd6b2e40-hyphen-2.8.9.tar.gz
	https://dev-www.libreoffice.org/src/icu4c-78.3-sources.tgz
	https://dev-www.libreoffice.org/src/icu4c-78.3-data.zip
	https://dev-www.libreoffice.org/src/libjpeg-turbo-3.1.4.1.tar.gz
	https://dev-www.libreoffice.org/src/lcms2-2.19.1.tar.gz
	https://dev-www.libreoffice.org/src/libassuan-3.0.2.tar.bz2
	https://dev-www.libreoffice.org/src/libeot-0.01.tar.bz2
	https://dev-www.libreoffice.org/src/libexttextcat-3.4.8.tar.xz
	https://dev-www.libreoffice.org/src/libgpg-error-1.61.tar.bz2
	https://dev-www.libreoffice.org/src/language-subtag-registry-2026-08-08.tar.bz2
	https://dev-www.libreoffice.org/src/liblangtag-0.6.8.tar.bz2
	https://dev-www.libreoffice.org/src/libnumbertext-1.0.11.tar.xz
	https://dev-www.libreoffice.org/src/libpng-1.6.58.tar.xz
	https://dev-www.libreoffice.org/src/tiff-4.7.2.tar.xz
	https://dev-www.libreoffice.org/src/libwebp-1.6.0.tar.gz
	https://dev-www.libreoffice.org/src/xmlsec1-1.3.12.tar.gz
	https://dev-www.libreoffice.org/src/26b3e95ddf3d9c077c480ea45874b3b8-lp_solve_5.5.tar.gz
	https://dev-www.libreoffice.org/src/md4c-release-0.5.3.tar.gz
	https://dev-www.libreoffice.org/src/mdds-3.1.0.tar.xz
	https://dev-www.libreoffice.org/src/zxcvbn-c-2.6.tar.gz
	https://dev-www.libreoffice.org/src/zxing-cpp-2.3.0.tar.gz
	https://dev-www.libreoffice.org/src/libmspub-0.1.5.tar.xz
	https://dev-www.libreoffice.org/src/libmwaw-0.3.23.tar.xz
	https://dev-www.libreoffice.org/src/mythes-1.2.6.tar.xz
	https://dev-www.libreoffice.org/src/libodfgen-0.1.8.tar.xz
	https://dev-www.libreoffice.org/src/openldap-2.6.13.tgz
	https://dev-www.libreoffice.org/src/openssl-3.5.7.tar.gz
	https://dev-www.libreoffice.org/src/liborcus-0.21.0.tar.xz
	https://dev-www.libreoffice.org/src/libpagemaker-0.0.4.tar.xz
	https://dev-www.libreoffice.org/src/pdfium-7471.tar.bz2
	https://dev-www.libreoffice.org/src/poppler-26.06.0.tar.xz
	https://dev-www.libreoffice.org/src/poppler-data-0.4.12.tar.gz
	https://dev-www.libreoffice.org/src/libqxp-0.0.3.tar.xz
	https://dev-www.libreoffice.org/src/raptor2-2.0.16.tar.gz
	https://dev-www.libreoffice.org/src/1f5def51ca0026cd192958ef07228b52-rasqal-0.9.33.tar.gz
	https://dev-www.libreoffice.org/src/e5be03eda13ef68aabab6e42aa67715e-redland-1.0.17.tar.gz
	https://dev-www.libreoffice.org/src/librevenge-0.0.6.tar.bz2
	https://dev-www.libreoffice.org/src/libstaroffice-0.0.8.tar.xz
	https://dev-www.libreoffice.org/src/libvisio-0.1.11.tar.xz
	https://dev-www.libreoffice.org/src/libwpd-0.10.3.tar.xz
	https://dev-www.libreoffice.org/src/libwpg-0.3.4.tar.xz
	https://dev-www.libreoffice.org/src/libwps-0.4.14.tar.xz
	https://dev-www.libreoffice.org/src/zstd-1.5.7.tar.gz
	https://dev-www.libreoffice.org/src/libzmf-0.0.2.tar.xz
"
S="${WORKDIR}/core-${_ELY_LO_REV}"
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/ELY-Open-Source/ElyOffice.git"
	EGIT_CHECKOUT_DIR="${WORKDIR}/ElyOffice"
else
	SRC_URI+=" https://github.com/ELY-Open-Source/ElyOffice/archive/refs/tags/v${PV}.tar.gz -> ElyOffice-${PV}.tar.gz"
	KEYWORDS="~amd64"
fi

EXPORT_FUNCTIONS src_unpack src_prepare src_configure src_compile src_install

DESCRIPTION="Private, patched LibreOfficeKit engine for ElyOffice"
HOMEPAGE="https://github.com/ELY-Open-Source/ElyOffice"
LICENSE="MPL-2.0 Apache-2.0 BSD BSD-2 Boost-1.0 GPL-2 LGPL-2.1 MIT
	Unicode-3.0 ZLIB IJG ISC libpng openssl"
SLOT="${PV}"
RESTRICT="test"

DEPEND="
	dev-libs/expat
	dev-libs/nspr
	dev-libs/nss
	media-libs/fontconfig
	media-libs/freetype:2
	net-misc/curl
	virtual/zlib
"
RDEPEND="${DEPEND}"
BDEPEND="
	${PYTHON_DEPS}
	app-arch/unzip
	app-arch/zip
	dev-build/autoconf
	dev-build/automake
	dev-build/libtool
	$(python_gen_any_dep 'dev-build/meson[${PYTHON_USEDEP}]')
	dev-build/ninja
	dev-lang/perl
	dev-perl/Archive-Zip
	dev-util/gperf
	dev-util/patchelf
	dev-vcs/git
	llvm-core/clang
	sys-devel/bison
	sys-devel/flex
	virtual/pkgconfig
"

python_check_deps() {
	python_has_version "dev-build/meson[${PYTHON_USEDEP}]"
}

ely-office-lok_src_unpack() {
	unpack "ely-libreoffice-${_ELY_LO_REV}.tar.gz"
	if [[ ${PV} == 9999 ]]; then
		git-r3_src_unpack
	else
		unpack "ElyOffice-${PV}.tar.gz"
	fi
}

ely-office-lok_src_prepare() {
	local office="${WORKDIR}/ElyOffice-${PV}"
	[[ ${PV} == 9999 ]] && office="${WORKDIR}/ElyOffice"
	local pin
	pin=$(awk '$1 == "fetch" && $2 == "libreoffice-core" { print $4 }' "${office}/scripts/fetch-references.sh")
	[[ ${pin} == ${_ELY_LO_REV} ]] || die "LibreOffice pin changed; update engine distfiles"
	local p
	for p in "${office}"/patches/libreoffice/*.patch; do
		git apply "${p}" || die "Failed to apply ${p##*/}"
	done
	# Source archives lack Git metadata used by CustomTarget_buildid.mk.
	if [[ -f desktop/CustomTarget_buildid.mk ]]; then
		sed -i "s|^desktop_buildid_ID := .*|desktop_buildid_ID := ${_ELY_LO_REV}|" desktop/CustomTarget_buildid.mk || die
		grep -qx "desktop_buildid_ID := ${_ELY_LO_REV}" desktop/CustomTarget_buildid.mk || die "Failed to set built-in LibreOffice build ID"
	fi
	default
}

ely-office-lok_src_configure() {
	tc-export CC CXX AR
	# PDFium uses Clang even in a GCC build; keep flags compatible with both.
	filter-lto
	strip-flags
	./autogen.sh \
		--with-vendor=ElyOffice --disable-gui --disable-gtk3 --disable-gtk4 \
		--disable-qt5 --disable-qt6 --disable-kf5 --disable-kf6 --disable-skia \
		--disable-cairo-canvas --disable-cups --disable-dbus --disable-gio \
		--disable-gstreamer-1-0 --disable-report-builder --disable-sdremote \
		--disable-sdremote-bluetooth --disable-coinmp --disable-dconf --disable-odk \
		--disable-postgresql-sdbc --disable-firebird-sdbc --disable-mariadb-sdbc \
		--without-java --without-help --without-helppack-integration \
		--disable-online-update --disable-extension-integration --disable-python \
		--disable-scripting-beanshell --disable-scripting-javascript \
		--disable-avmedia --disable-breakpad --enable-release-build --enable-mergelibs \
		--disable-lto --without-system-libs --with-system-curl --with-system-expat \
		--with-system-zlib --without-system-libxml --disable-werror --disable-ccache \
		--without-fonts --without-myspell-dicts --with-system-dicts \
		--disable-gpgmepp --disable-poppler --disable-ldap \
		--with-galleries=no --with-theme=colibre --with-lang=en-US \
		--disable-fetch-external --with-external-tar="${DISTDIR}" \
		--with-parallelism="$(makeopts_jobs)" || die
}

ely-office-lok_src_compile() {
	emake build
}

ely-office-lok_src_install() {
	local office="${WORKDIR}/ElyOffice-${PV}"
	[[ ${PV} == 9999 ]] && office="${WORKDIR}/ElyOffice"
	# Source archives lack the Git metadata used to generate the runtime build ID.
	sed -i "s/^buildid=.*/buildid=${_ELY_LO_REV}/" instdir/program/versionrc || die
	grep -qx "buildid=${_ELY_LO_REV}" instdir/program/versionrc || die "Missing LibreOffice build ID"
	cp "${office}/packaging/libreoffice/ely.xcd" instdir/share/registry/ || die
	local lib paths
	while IFS= read -r -d '' lib; do
		paths=$(patchelf --print-rpath "${lib}" 2>/dev/null) || continue
		if [[ ${paths} == *"${WORKDIR}"* ]]; then
			patchelf --set-rpath '$ORIGIN' "${lib}" || die
		fi
	done < <(find instdir -type f -print0)
	bash "${office}/scripts/kernel-id.sh" instdir instdir/program/ely-kernel-id || die
	dodir "/usr/libexec/${PN}-${PV}"
	cp -a instdir/. "${ED}/usr/libexec/${PN}-${PV}/" || die
	dodoc COPYING COPYING.LGPL COPYING.MPL
}
