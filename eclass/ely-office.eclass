# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: ely-office.eclass
# @MAINTAINER:
# osustllok@gmail.com
# @SUPPORTED_EAPIS: 8
# @BLURB: Source builds of the released ElyOffice applications
# @DESCRIPTION:
# Shares the workspace, locked dependencies and private worker installation.

case ${EAPI} in
	8) ;;
	*) die "Unsupported EAPI ${EAPI}" ;;
esac

RUST_MIN_VER="1.100.0"
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/ELY-Open-Source/ElyOffice.git"
else
	inherit ely-office-crates
fi
inherit cargo desktop toolchain-funcs xdg

EXPORT_FUNCTIONS src_unpack src_prepare src_configure src_compile src_install

HOMEPAGE="https://github.com/ELY-Open-Source/ElyOffice"
if [[ ${PV} != 9999 ]]; then
	SRC_URI="
		https://github.com/ELY-Open-Source/ElyOffice/archive/refs/tags/v${PV}.tar.gz -> ElyOffice-${PV}.tar.gz
		${CARGO_CRATE_URIS}
	"
	S="${WORKDIR}/ElyOffice-${PV}"
	KEYWORDS="~amd64"
fi
LICENSE="MIT Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD-2 BSD Boost-1.0
	CC0-1.0 CDLA-Permissive-2.0 ISC MPL-2.0 UoI-NCSA Unicode-3.0 ZLIB OFL-1.1"
SLOT="0"
# Tests require a graphical session and upstream document fixtures.
RESTRICT="test"

DEPEND="
	dev-libs/openssl:=
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype:2
	net-misc/curl
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
"
RDEPEND="${DEPEND}
	!app-office/${PN}-bin
	media-libs/vulkan-loader
	x11-misc/xdg-utils
"
BDEPEND="virtual/pkgconfig"

case ${PN} in
	ely-doc|ely-table|ely-show)
		RDEPEND+=" ~app-office/ely-office-lok-${PV}:${PV}"
		;;
	ely-pdf|ely-mark)
		LICENSE+=" AGPL-3 Apache-2.0 BSD BSD-2 GPL-2 IJG ZLIB"
		if [[ ${PV} != 9999 ]]; then
			SRC_URI+=" https://github.com/ELY-Open-Source/ElyOffice/releases/download/v${PV}/ElyOffice-${PV}-59172feda8b8-upstream-source.tar.gz"
		fi
		;;
esac
case ${PN} in
	ely-tree|ely-mark) RDEPEND+=" dev-vcs/git dev-vcs/git-lfs" ;;
esac
if [[ ${PN} == ely-pdf ]]; then
	for _ely_lang in eng chi_sim chi_tra; do
		SRC_URI+=" https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/87416418657359cb625c412a48b6e1d6d41c29bd/${_ely_lang}.traineddata -> ely-${_ely_lang}-87416418.traineddata"
	done
	unset _ely_lang
fi

ely-office_src_unpack() {
	if [[ ${PV} == 9999 ]]; then
		git-r3_src_unpack
		cargo_live_src_unpack
		case ${PN} in
			ely-pdf|ely-mark)
				local rev
				rev=$(awk '$1 == "fetch" && $2 == "mupdf" { print $4 }' "${S}/scripts/fetch-references.sh")
				[[ ${rev} =~ ^[0-9a-f]{40}$ ]] || die "Cannot find pinned MuPDF revision"
				# The pinned commit can be outside MuPDF's default branch.
				EGIT_CLONE_TYPE=mirror git-r3_fetch https://github.com/ArtifexSoftware/mupdf.git "${rev}"
				git-r3_checkout https://github.com/ArtifexSoftware/mupdf.git "${S}/engines/mupdf-src"
				;;
		esac
	else
		cargo_src_unpack
		case ${PN} in
			ely-pdf|ely-mark)
				mkdir -p "${S}/engines" || die
				mv "${WORKDIR}/mupdf-src" "${S}/engines/mupdf-src" || die
				;;
		esac
	fi
}

ely-office_src_prepare() {
	default
	if [[ ${PV} != 9999 ]]; then
		local crate uri rev dir
		for crate in "${!GIT_CRATES[@]}"; do
			IFS=";" read -r uri rev dir <<< "${GIT_CRATES[${crate}]}"
			sed -i "/^${crate}[[:space:]]*=/s|git = \"${uri}\\(\\.git\\)\\?\", rev = \"${rev}\"|path = \"${WORKDIR}/${dir//%commit%/${rev}}\"|" \
				Cargo.toml || die
		done
		cargo_update_crates
	fi
	case ${PN} in
		ely-pdf|ely-mark)
			if [[ ${PV} == 9999 ]]; then
				pushd engines/mupdf-src > /dev/null || die
				eapply "${S}"/patches/mupdf/*.patch
				popd > /dev/null || die
			fi
			# Use Gentoo's shared OpenSSL instead of requiring libcrypto.a.
			sed -i \
				-e 's|crypto\.is_file()|true|' \
				-e 's|println!("cargo:rustc-link-arg-bin={bin}={}", crypto\.display());|println!("cargo:rustc-link-arg-bin={bin}=-lcrypto");|' \
				crates/ely-pdf-worker/build.rs || die
			grep -q 'cargo:rustc-link-arg-bin={bin}=-lcrypto' crates/ely-pdf-worker/build.rs || die "Failed to patch libcrypto linkage"
			;;
	esac
}

ely-office_src_configure() {
	local args=( --frozen -p "path+file://${S}/apps/${PN}" )
	case ${PN} in
		ely-doc|ely-table|ely-show) args+=( -p ely-lok --bin "${PN}" --bin ely-lok-worker ) ;;
		ely-pdf|ely-mark) args+=( -p ely-pdf-worker ) ;;
	esac
	cargo_src_configure "${args[@]}"
}

ely-office_src_compile() {
	case ${PN} in
		ely-pdf|ely-mark)
			tc-export CC CXX AR
			emake -C engines/mupdf-src OUT="${S}/engines/mupdf-build" \
				build=release HAVE_X11=no HAVE_GLUT=no HAVE_CURL=no \
				HAVE_LIBCRYPTO=yes tesseract=yes LIB_CFLAGS="${CFLAGS} -fPIC" \
				libs "${S}/engines/mupdf-build/libmupdf-pkcs7.a"
			;;
	esac
	cargo_src_compile
}

ely-office_src_install() {
	exeinto "/usr/libexec/${PN}"
	doexe "$(cargo_target_dir)/${PN}"
	dosym "../libexec/${PN}/${PN}" "/usr/bin/${PN}"
	case ${PN} in
		ely-doc|ely-table|ely-show)
			doexe "$(cargo_target_dir)/ely-lok-worker"
			dosym "../ely-office-lok-${PV}" "/usr/libexec/${PN}/libreoffice"
			;;
		ely-pdf|ely-mark) doexe "$(cargo_target_dir)/ely-pdf-worker" ;;
	esac
	if [[ ${PN} == ely-pdf ]]; then
		insinto "/usr/libexec/${PN}/tessdata"
		local lang
		for lang in eng chi_sim chi_tra; do
			newins "${DISTDIR}/ely-${lang}-87416418.traineddata" "${lang}.traineddata"
		done
	fi
	bash packaging/linux/package.sh --desktop "${PN}" > "${T}/${PN}.desktop" || die
	domenu "${T}/${PN}.desktop"
	doicon -s 512 "assets/icons/${PN}.png"
	dodoc README.md LICENSE
}
