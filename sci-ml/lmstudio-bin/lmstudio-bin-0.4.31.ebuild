# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop pax-utils xdg

# Linux artifacts append a numeric build suffix to PV. Bump BUILD for a re-spin.
BUILD=1
MY_PV="${PV}-${BUILD}"

DESCRIPTION="Discover, download, and run LLMs locally (Electron desktop app)"
HOMEPAGE="https://lmstudio.ai/"
SRC_URI="
	amd64? (
		https://installers.lmstudio.ai/linux/x64/${MY_PV}/LM-Studio-${MY_PV}-x64.deb
			-> ${P}_amd64.deb
	)
"

S="${WORKDIR}"

LICENSE="LM-Studio"
SLOT="0"
KEYWORDS="-* ~amd64"

# Proprietary prebuilt application; do not redistribute or strip bundled binaries.
RESTRICT="bindist mirror strip test"

# Derived from bundled ELF DT_NEEDED entries and upstream's Debian dependencies.
# The optional CUDA backend uses the driver-provided libcuda at runtime.
RDEPEND="
	virtual/libudev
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
	virtual/libcrypt:=
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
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
QA_PREBUILT="opt/LM-Studio/*"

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
	insinto /opt
	mkdir -p "${ED}/opt" || die
	cp -a "${S}/opt/LM-Studio" "${ED}/opt/" || die "Failed to install /opt/LM-Studio tree"

	# Match Gentoo's Electron sandbox permissions for hardened kernels.
	fperms 4711 /opt/LM-Studio/chrome-sandbox

	# Permit V8/JIT memory mappings on PaX kernels.
	pax-mark m "${ED}/opt/LM-Studio/lm-studio"

	# Convenience launcher on PATH (upstream's postinst points the
	# update-alternatives symlink at this same target).
	dosym ../../opt/LM-Studio/lm-studio /usr/bin/lm-studio

	# Normalize the launcher and remove the invalid lowercase category key.
	local desktop="${S}/usr/share/applications/ai.elementlabs.lmstudio.desktop"
	[[ -f "${desktop}" ]] || die "expected desktop file missing: ${desktop}"
	sed -i \
		-e '/^category=/d' \
		-e 's|^Exec=/opt/LM-Studio/lm-studio |Exec=lm-studio |' \
		-e 's|^Categories=Development;$|Categories=Development;Utility;|' \
		"${desktop}" \
		|| die "sed on desktop file failed"
	domenu "${desktop}"

	local icon size
	for icon in "${S}"/usr/share/icons/hicolor/*/apps/lm-studio.png; do
		size=$(basename "$(dirname "$(dirname "${icon}")")")
		newicon -s "${size%x*}" "${icon}" lm-studio.png
	done
}

pkg_postinst() {
	xdg_pkg_postinst

	elog ""
	elog "LM Studio stores models and settings under ~/.lmstudio."
	elog "Launch it from your menu or by running: lm-studio"
	elog ""
	elog "A modern x86-64 CPU with AVX2 is required."
	elog ""
	elog "GPU acceleration: LM Studio ships Vulkan and ROCm/llama.cpp"
	elog "backends and selects a runtime from its in-app settings. On some"
	elog "AMD cards whose ISA is not recognised by the bundled ROCm libs,"
	elog "export HSA_OVERRIDE_GFX_VERSION to the matching gfx version before"
	elog "launching, e.g. for RDNA2 (gfx1030):"
	elog "    HSA_OVERRIDE_GFX_VERSION=10.3.0 lm-studio"
	elog ""
}
