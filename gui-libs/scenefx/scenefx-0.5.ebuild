# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

if [[ ${PV} == 9999 ]]; then
	EGIT_REPO_URI="https://github.com/wlrfx/scenefx"
	inherit git-r3
else
	SRC_URI="https://github.com/wlrfx/scenefx/archive/${PV}.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/${PN}-${PV}"
	KEYWORDS="~amd64 ~arm64"
fi

DESCRIPTION="A replacement for the wlroots scene API with eye-candy effects"
HOMEPAGE="https://github.com/wlrfx/scenefx"

LICENSE="MIT"
SLOT="0"
IUSE="examples X"

DEPEND="
	>=dev-libs/wayland-1.24.0
	>=gui-libs/wlroots-0.20.0:0.20=[X?]
	media-libs/libglvnd
	media-libs/mesa[egl(+),gles2(+)]
	>=x11-libs/libdrm-2.4.129
	>=x11-libs/libxkbcommon-1.8.0
	>=x11-libs/pixman-0.43.0
"
RDEPEND="${DEPEND}"
BDEPEND="
	>=dev-build/meson-1.3
	dev-build/ninja
	>=dev-libs/wayland-protocols-1.41
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Drenderers='gles2'
		-Dcolor-management=disabled
		$(meson_use examples)
	)

	meson_src_configure
}
