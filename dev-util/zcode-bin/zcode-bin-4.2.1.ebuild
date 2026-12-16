# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop pax-utils xdg

DESCRIPTION="Agentic Development Environment desktop app from Z.ai (GLM harness)"
HOMEPAGE="https://zcode.z.ai/"
SRC_URI="
	amd64? (
		https://cdn-zcode.z.ai/zcode/electron/releases/${PV}/linux-x64/ZCode-${PV}-linux-x64.deb
			-> ${P}_amd64.deb
	)
"

S="${WORKDIR}"

LICENSE="ZCode-EULA"
SLOT="0"
KEYWORDS="-* ~amd64"

# Proprietary prebuilt application; do not redistribute or strip bundled binaries.
RESTRICT="bindist mirror strip"

# Derived from bundled ELF DT_NEEDED entries and upstream's Debian dependencies.
RDEPEND="
	app-accessibility/at-spi2-core
	app-crypt/libsecret
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/mesa
	net-print/cups
	sys-apps/dbus
	sys-apps/util-linux
	virtual/libudev
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libnotify
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libxkbcommon
	x11-libs/libXrandr
	x11-libs/libXScrnSaver
	x11-libs/libXtst
	x11-libs/pango
	x11-misc/xdg-utils
"
BDEPEND="
	app-arch/xz-utils
"

# The whole application tree is prebuilt; skip QA on it.
QA_PREBUILT="opt/ZCode/*"

src_unpack() {
	local deb="${DISTDIR}/${P}_amd64.deb"

	mkdir -p "${S}" || die
	cd "${S}" || die

	# .deb is an ar archive of {debian-binary, control.tar.*, data.tar.xz}.
	ar x "${deb}" || die "ar x failed on ${deb}"
	unpack ./data.tar.xz
}

src_install() {
	# Preserve executable modes in the bundled application tree.
	mkdir -p "${ED}/opt" || die
	cp -a "${S}/opt/ZCode" "${ED}/opt/" || die "Failed to install /opt/ZCode tree"

	# Drop the AArch64 SSH helper shipped in the amd64 artifact.
	rm -f "${ED}/opt/ZCode/resources/app.asar.unpacked/node_modules/ssh2/lib/protocol/crypto/build/Release/sshcrypto.node" || die

	# Match Gentoo's Electron sandbox permissions for hardened kernels.
	fperms 4711 /opt/ZCode/chrome-sandbox

	# Permit V8/JIT memory mappings on PaX kernels.
	pax-mark m "${ED}/opt/ZCode/zcode"

	# Convenience launcher on PATH (mirrors the .deb postinst symlink).
	dosym ../../opt/ZCode/zcode /usr/bin/zcode

	# Use the PATH launcher in the desktop entry.
	local desktop="${S}/usr/share/applications/zcode.desktop"
	[[ -f "${desktop}" ]] || die "expected desktop file missing: ${desktop}"
	sed -i \
		-e 's|^Exec=/opt/ZCode/zcode |Exec=zcode |' \
		"${desktop}" \
		|| die "sed on desktop file failed"
	domenu "${desktop}"

	local icon size
	for icon in "${S}"/usr/share/icons/hicolor/*/apps/zcode.png; do
		size=$(basename "$(dirname "$(dirname "${icon}")")")
		newicon -s "${size%x*}" "${icon}" zcode.png
	done
}

pkg_postinst() {
	xdg_pkg_postinst

	elog ""
	elog "ZCode stores its configuration, plugins, and workspaces under"
	elog "~/.zcode. Launch it from your menu or by running: zcode"
	elog ""
	elog "Signing in with a Z.ai account is required to use the bundled"
	elog "GLM models. See https://zcode.z.ai/en/docs/install for setup."
	elog ""
	elog "Updates arrive as new ebuild versions: the in-app auto-updater"
	elog "cannot write to /opt/ZCode under the package manager."
	elog ""
	elog "Per the ZCode terms, use of the service and its output without"
	elog "a paid subscription is limited to non-commercial, personal"
	elog "research and study purposes."
	elog ""
}
