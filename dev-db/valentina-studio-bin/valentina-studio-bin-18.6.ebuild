# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

# Upstream uses the full release in the directory and only the major version in the basename.
MY_PV_DIR="${PV}"
MY_PV_MAJOR="${PV%%.*}"

DESCRIPTION="GUI client for DuckDB, ValentinaDB, MongoDB, MySQL, PostgreSQL, MSSQL & SQLite"
HOMEPAGE="https://www.valentina-db.net/"
SRC_URI="
	amd64? (
		https://valentina-db.com/download/prev_releases/${MY_PV_DIR}/lin_64/vstudio_x64_${MY_PV_MAJOR}_lin.deb
			-> ${P}_amd64.deb
	)
"

S="${WORKDIR}"

LICENSE="Valentina-EULA"
SLOT="0"
KEYWORDS="-* ~amd64"

# Proprietary prebuilt application; do not redistribute or strip bundled binaries.
RESTRICT="bindist mirror strip"

# Host libraries required by the application, Qt plugins, and database drivers.
RDEPEND="
	app-arch/brotli
	app-arch/zstd
	dev-libs/glib:2
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libglvnd
	media-libs/mesa
	sys-apps/dbus
	sys-devel/gcc
	virtual/krb5
	virtual/zlib
	x11-libs/libX11
	x11-libs/libdrm
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	x11-libs/xcb-util
	x11-libs/xcb-util-cursor
	x11-libs/xcb-util-image
	x11-libs/xcb-util-keysyms
	x11-libs/xcb-util-renderutil
	x11-libs/xcb-util-wm
"
BDEPEND="
	app-arch/xz-utils
"

# Skip QA on the prebuilt blob tree.
QA_PREBUILT="opt/VStudio/*"
QA_FLAGS_IGNORED="opt/VStudio/.*"

src_unpack() {
	local deb="${DISTDIR}/${P}_amd64.deb"

	mkdir -p "${S}" || die
	cd "${S}" || die

	ar x "${deb}" || die "ar x failed on ${deb}"
	unpack ./data.tar.xz
}

src_install() {
	# Preserve executable modes in the bundled application tree.
	mkdir -p "${ED}/opt" || die
	cp -a "${S}/opt/VStudio" "${ED}/opt/" || die "Failed to install /opt/VStudio tree"

	# Replace the malformed Python forwarding ELF with a relative library symlink.
	rm -f "${ED}/opt/VStudio/vcomponents/vextensions/python3/lib/libpython3.so" || die
	dosym libpython3.13.so.1.0 /opt/VStudio/vcomponents/vextensions/python3/lib/libpython3.so

	# Expose both the upstream and product command names.
	dosym ../../opt/VStudio/vstudio /usr/bin/vstudio
	dosym ../../opt/VStudio/vstudio /usr/bin/valentina-studio

	# Normalize the desktop name, generic name, and icon for launcher search.
	local desktop="${S}/usr/share/applications/vstudio.desktop"
	[[ -f "${desktop}" ]] || die "expected desktop file missing: ${desktop}"
	sed -i \
		-e 's|^Icon=/opt/VStudio/Resources/vstudio\.png$|Icon=vstudio|' \
		-e 's|^Name=VStudio$|Name=Valentina Studio|' \
		-e 's|^GenericName\(\[[^]]*\]\)\?=VStudio$|GenericName\1=Database Manager|' \
		"${desktop}" \
		|| die "sed on desktop file failed"
	domenu "${desktop}"

	newicon -s 128 "${S}/opt/VStudio/Resources/vstudio.png" vstudio.png
}

pkg_postinst() {
	xdg_pkg_postinst

	elog ""
	elog "Valentina Studio Free Edition requires a no-cost serial number"
	elog "from Paradigma Software. On first launch the GUI shows a"
	elog "registration dialog; alternatively, order one in advance at:"
	elog "    https://valentina-db.com/en/store/vstudio"
	elog ""
}
