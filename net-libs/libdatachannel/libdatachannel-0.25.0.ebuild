# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="WebRTC Data Channels, WebRTC Media Transport and WebSockets library"
HOMEPAGE="https://libdatachannel.org/
	https://github.com/paullouisageneau/libdatachannel"
SRC_URI="
	https://github.com/paullouisageneau/libdatachannel/archive/refs/tags/v${PV}.tar.gz
		-> ${P}.gh.tar.gz
"

LICENSE="MPL-2.0"
SLOT="0/$(ver_cut 1-2)"
KEYWORDS="~amd64 ~arm64"
IUSE="media test websocket"

# The suite connects peers through public STUN servers.
PROPERTIES="test_network"
RESTRICT="!test? ( test )"

RDEPEND="
	dev-libs/openssl:=
	>=net-libs/libjuice-1.7.6:=
	net-libs/usrsctp
	media? ( net-libs/libsrtp:2= )
"
DEPEND="
	${RDEPEND}
	dev-cpp/plog
"

src_configure() {
	local mycmakeargs=(
		-DNO_EXAMPLES=ON
		-DNO_MEDIA=$(usex !media)
		-DNO_TESTS=$(usex !test)
		-DNO_WEBSOCKET=$(usex !websocket)
		-DUSE_GNUTLS=OFF
		-DUSE_MBEDTLS=OFF
		-DUSE_NICE=OFF
		-DUSE_SYSTEM_JUICE=ON
		-DUSE_SYSTEM_PLOG=ON
		-DUSE_SYSTEM_SRTP=ON
		-DUSE_SYSTEM_USRSCTP=ON
		-DWARNINGS_AS_ERRORS=OFF
	)
	cmake_src_configure
}

src_test() {
	"${BUILD_DIR}"/tests || die "tests failed"
}
