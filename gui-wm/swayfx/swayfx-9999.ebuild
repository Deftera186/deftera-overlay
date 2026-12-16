# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit fcaps meson optfeature git-r3

DESCRIPTION="SwayFX: Sway, but with eye candy!"
HOMEPAGE="https://github.com/wlrfx/swayfx"
EGIT_REPO_URI="https://github.com/wlrfx/swayfx"

LICENSE="MIT"
SLOT="0"
IUSE="+man +swaybar +swaynag tray wallpapers X"
REQUIRED_USE="tray? ( swaybar )"
PROPERTIES="live"

DEPEND="
	>=dev-libs/json-c-0.13:0=
	dev-libs/libevdev
	>=dev-libs/libinput-1.26.0:0=
	dev-libs/libpcre2
	>=dev-libs/wayland-1.21.0
	=gui-libs/scenefx-0.5*
	media-libs/libglvnd
	sys-auth/seatd:=
	virtual/libudev
	x11-libs/cairo
	x11-libs/libdrm
	>=x11-libs/libxkbcommon-1.5.0
	x11-libs/pango
	x11-libs/pixman
	swaybar? ( x11-libs/gdk-pixbuf:2 )
	tray? ( || (
		sys-apps/systemd
		sys-auth/elogind
		sys-libs/basu
	) )
	wallpapers? ( gui-apps/swaybg[gdk-pixbuf(+)] )
	X? ( x11-libs/libxcb:0=
		 x11-libs/xcb-util-wm
	)
"
DEPEND+="
	>=gui-libs/wlroots-0.20.0:0.20=[X?]
"
RDEPEND="
	dev-libs/glib
	x11-misc/xkeyboard-config
	!!gui-wm/sway
	${DEPEND}
"
BDEPEND="
	>=dev-build/meson-1.3
	>=dev-libs/wayland-protocols-1.41
	dev-util/wayland-scanner
	virtual/pkgconfig
"
BDEPEND+="man? ( >=app-text/scdoc-1.9.2 )"

FILECAPS=(
	cap_sys_nice usr/bin/sway # reflect ">=gui-wm/sway-1.9"
)

src_configure() {
	local emesonargs=(
		$(meson_feature man man-pages)
		$(meson_feature tray)
		$(meson_feature swaybar gdk-pixbuf)
		$(meson_use swaynag)
		$(meson_use swaybar)
		$(meson_use wallpapers default-wallpaper)
		-Dfish-completions=true
		-Dzsh-completions=true
		-Dbash-completions=true
	)

	meson_src_configure
}

src_install() {
	meson_src_install
	insinto /usr/share/xdg-desktop-portal
	doins "${FILESDIR}/sway-portals.conf"
}

pkg_postinst() {
	fcaps_pkg_postinst

	optfeature_header "There are several packages that may be useful with swayfx:"
	optfeature "wallpaper utility" gui-apps/swaybg
	optfeature "idle management utility" gui-apps/swayidle
	optfeature "simple screen locker" gui-apps/swaylock
	optfeature "lightweight notification daemon" gui-apps/mako
}
