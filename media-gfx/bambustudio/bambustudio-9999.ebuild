# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

WX_GTK_VER="3.2-gtk3"
MY_PN="BambuStudio"
# Pinned by deps/OpenMeshCraft/OpenMeshCraft.cmake
OMC_COMMIT="0e8d12c3df54804393593ab5d86c05caa340cbee"
# Pinned by src/slic3r/GUI/DeviceWeb/CMakeLists.txt
PNPM_PV="10.12.1"

if [[ ${PV} == 9999 ]]; then
	EGIT_REPO_URI="https://github.com/bambulab/BambuStudio.git"
	EGIT_BRANCH="master"
	inherit git-r3
fi

inherit cmake flag-o-matic multiprocessing toolchain-funcs xdg

# Ignore old CMake declarations in unused deps/sandboxes; the configured
# top-level project requires 3.13 and sets its own CMake 4 policy floor.
CMAKE_QA_COMPAT_SKIP=1

DESCRIPTION="PC Software for BambuLab's 3D printers"
HOMEPAGE="https://bambulab.com/en/download/studio
	https://github.com/bambulab/BambuStudio"

SRC_URI="
	https://github.com/bambulab/OpenMeshCraft/archive/${OMC_COMMIT}.tar.gz
		-> OpenMeshCraft-${OMC_COMMIT}.gh.tar.gz
	https://registry.npmjs.org/pnpm/-/pnpm-${PNPM_PV}.tgz
"

if [[ ${PV} != 9999 ]]; then
	SRC_URI+=" https://github.com/bambulab/${MY_PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/${MY_PN}-${PV}"
	KEYWORDS="~amd64"
fi

LICENSE="AGPL-3 Apache-2.0 Boost-1.0 BSD GPL-2 GPL-3 LGPL-2.1+ LGPL-3 MIT MPL-2.0"
SLOT="0"
# Building the embedded DeviceWeb React frontend runs locked pnpm install.
RESTRICT="network-sandbox test"

PATCHES=(
	"${FILESDIR}/${PN}-02.09.02.62-cmake-system-deps.patch"
	"${FILESDIR}/${PN}-02.09.02.62-boost-1.91.patch"
	"${FILESDIR}/${PN}-02.09.02.62-cgal-6.2.patch"
	"${FILESDIR}/${PN}-02.09.02.62-occt-8.0.patch"
	"${FILESDIR}/${PN}-02.09.02.62-wx-release-asserts.patch"
)

RDEPEND="
	!media-gfx/bambustudio-bin
	dev-cpp/eigen:3
	dev-cpp/nlohmann_json:=
	dev-cpp/tbb:=
	dev-libs/boost:=[nls]
	dev-libs/cereal
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/gmp:=
	dev-libs/mpfr:=
	dev-libs/openssl:=
	dev-libs/wayland
	media-gfx/openvdb:=
	media-libs/assimp:=
	media-libs/fontconfig
	media-libs/freetype:2
	media-libs/glew:0=
	media-libs/glfw
	media-libs/gst-plugins-base:1.0[X]
	media-libs/gstreamer:1.0
	media-libs/libharu:=
	media-libs/libjpeg-turbo:=
	media-libs/libnoise
	media-libs/libpng:0=
	media-libs/mesa
	media-libs/opencv:=[jpeg,png]
	media-libs/tiff:=
	media-video/ffmpeg:=
	net-libs/webkit-gtk:4.1
	net-misc/curl[adns]
	sci-libs/libigl
	sci-libs/nlopt
	>=sci-libs/opencascade-7.8.0:=
	>=sci-mathematics/cgal-6.0:=
	sys-apps/dbus
	virtual/opengl
	virtual/zlib:=
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/pango
	x11-libs/wxGTK:${WX_GTK_VER}=[X,curl,gstreamer,opengl,webkit]
"
DEPEND="${RDEPEND}
	dev-cpp/parallel-hashmap
	dev-libs/libfmt
"
BDEPEND="
	>=net-libs/nodejs-22.0.0[npm]
	sys-devel/gettext
	virtual/pkgconfig
"

src_unpack() {
	default
	if [[ ${PV} == 9999 ]]; then
		git-r3_src_unpack
	fi
}

src_prepare() {
	# Prepare BambuStudio's OpenMeshCraft boolean backend with system deps.
	local omc_dir="${WORKDIR}/OpenMeshCraft-${OMC_COMMIT}"
	cp deps/OpenMeshCraft/CMakeLists.txt.in "${omc_dir}/CMakeLists.txt" || die
	cp deps/OpenMeshCraft/OpenMeshCraftConfig.cmake.in "${omc_dir}/OpenMeshCraftConfig.cmake.in" || die
	cp -r deps/OpenMeshCraft/wrapper "${omc_dir}/bambu_wrapper" || die

	pushd "${omc_dir}" >/dev/null || die
	eapply "${S}/deps/OpenMeshCraft/0001-OpenMeshCraft-coplanar-crash-fix.patch"
	eapply "${S}/deps/OpenMeshCraft/0002-OpenMeshCraft-coincident-winding-labels-export.patch"
	popd >/dev/null || die

	cat > "${omc_dir}/external/CMakeLists.txt" <<-EOF || die
		find_package(TBB REQUIRED CONFIG)
		find_library(OMC_GMP_LIBRARY NAMES gmp REQUIRED)
		find_path(OMC_GMP_INCLUDE_DIR NAMES gmp.h REQUIRED)
		add_library(GMP UNKNOWN IMPORTED GLOBAL)
		set_target_properties(GMP PROPERTIES
			INTERFACE_INCLUDE_DIRECTORIES "\${OMC_GMP_INCLUDE_DIR}"
			IMPORTED_LOCATION "\${OMC_GMP_LIBRARY}")

		find_library(OMC_MPFR_LIBRARY NAMES mpfr REQUIRED)
		find_path(OMC_MPFR_INCLUDE_DIR NAMES mpfr.h REQUIRED)
		add_library(MPFR UNKNOWN IMPORTED GLOBAL)
		set_target_properties(MPFR PROPERTIES
			INTERFACE_INCLUDE_DIRECTORIES "\${OMC_MPFR_INCLUDE_DIR}"
			IMPORTED_LOCATION "\${OMC_MPFR_LIBRARY}")

		add_library(Eigen3 INTERFACE IMPORTED GLOBAL)
		set_target_properties(Eigen3 PROPERTIES
			INTERFACE_INCLUDE_DIRECTORIES "${ESYSROOT}/usr/include/eigen3")

		add_library(phmap INTERFACE IMPORTED GLOBAL)
		set_target_properties(phmap PROPERTIES
			INTERFACE_INCLUDE_DIRECTORIES "${ESYSROOT}/usr/include")

		add_subdirectory(\${CMAKE_CURRENT_SOURCE_DIR}/shewchuk-predicates EXCLUDE_FROM_ALL)

		add_library(tbb INTERFACE IMPORTED GLOBAL)
		set_target_properties(tbb PROPERTIES INTERFACE_LINK_LIBRARIES TBB::tbb)
	EOF

	cat > "${WORKDIR}/pnpm-wrapper.sh" <<-EOF || die
		#!/bin/sh
		exec "${EPREFIX}/usr/bin/node" "${WORKDIR}/package/bin/pnpm.cjs" "\$@"
	EOF
	chmod +x "${WORKDIR}/pnpm-wrapper.sh" || die

	cmake_src_prepare
}

_bambu_build_omc() {
	local omc_dir="${WORKDIR}/OpenMeshCraft-${OMC_COMMIT}"
	cmake -S "${omc_dir}" -B "${WORKDIR}/omc-build" \
		-DCMAKE_AR="$(type -P "$(tc-getAR)")" \
		-DCMAKE_RANLIB="$(type -P "$(tc-getRANLIB)")" \
		-DCMAKE_C_COMPILER="$(tc-getCC)" \
		-DCMAKE_CXX_COMPILER="$(tc-getCXX)" \
		-DCMAKE_C_FLAGS="${CPPFLAGS} ${CFLAGS}" \
		-DCMAKE_CXX_FLAGS="${CPPFLAGS} ${CXXFLAGS}" \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="${WORKDIR}/deps-root/usr" \
		-DCMAKE_INSTALL_LIBDIR=lib \
		-DBUILD_SHARED_LIBS=OFF \
		-DCMAKE_POSITION_INDEPENDENT_CODE=ON \
		-DOMC_BUILD_TEST=OFF \
		-DOMC_MASTER_PROJECT=OFF \
		-DOMC_BUILD_PREDICATES_GENERATOR=OFF \
		-DOMC_USE_STD_FORMAT=ON \
		-DOMC_CMAKE_ENABLE_AVX=OFF \
		-DOMC_CMAKE_ENABLE_AVX2=OFF \
		-DOMC_CMAKE_ENABLE_FMA=OFF \
		-Wno-dev || die "OpenMeshCraft configure failed"
	cmake --build "${WORKDIR}/omc-build" -j"$(makeopts_jobs)" \
		|| die "OpenMeshCraft build failed"
	cmake --install "${WORKDIR}/omc-build" \
		|| die "OpenMeshCraft install failed"
}

src_configure() {
	filter-lto
	filter-flags -fuse-ld=mold
	CMAKE_BUILD_TYPE="Release"

	append-cppflags -DNDEBUG
	local wxconf="${ESYSROOT}/usr/$(get_libdir)/wx/config"
	if [[ -x ${wxconf}/${CHOST}-gtk3-unicode-3.2 ]]; then
		wxconf+="/${CHOST}-gtk3-unicode-3.2"
	else
		wxconf+="/gtk3-unicode-3.2"
	fi
	[[ -x ${wxconf} ]] || die "wxGTK 3.2 configuration not found"
	export WX_CONFIG="${wxconf}" WX_ECLASS_CONFIG="${wxconf}"

	_bambu_build_omc

	local mycmakeargs=(
		# Upstream substitutes these values verbatim into C preprocessor tests.
		-DBBL_RELEASE_TO_PUBLIC=1
		-DBBL_INTERNAL_TESTING=0
		-DFLATPAK=ON
		-DSLIC3R_FHS=ON
		-DSLIC3R_GTK=3
		-DSLIC3R_GUI=ON
		-DSLIC3R_PCH=OFF
		-DSLIC3R_STATIC=OFF
		-DSLIC3R_BUILD_TESTS=OFF
		-DSLIC3R_ENABLE_OPENMESHCRAFT_BOOLEAN=ON
		-DOPENVDB_FIND_MODULE_PATH="/usr/$(get_libdir)/cmake/OpenVDB"
		-DLIBNOISE_INCLUDE_DIR="${ESYSROOT}/usr/include/libnoise"
		-DLIBNOISE_LIBRARY="${ESYSROOT}/usr/$(get_libdir)/liblibnoise_static.a"
		-DCMAKE_PREFIX_PATH="${WORKDIR}/deps-root/usr"
		-DwxWidgets_CONFIG_EXECUTABLE="${WX_CONFIG}"
		-DNODE_EXECUTABLE="${EPREFIX}/usr/bin/node"
		-DPNPM_EXECUTABLE="${WORKDIR}/pnpm-wrapper.sh"
		-Wno-dev
	)

	cmake_src_configure
}

src_compile() {
	export HOME="${WORKDIR}"
	export XDG_CACHE_HOME="${WORKDIR}/.cache"
	export CI=true
	cmake_src_compile
}

src_install() {
	cmake_src_install
}
