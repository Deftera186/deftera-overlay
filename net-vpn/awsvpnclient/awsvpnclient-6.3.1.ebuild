# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop systemd xdg

DESCRIPTION="AWS Client VPN desktop client"
HOMEPAGE="https://aws.amazon.com/vpn/client-vpn-download/"
SRC_URI="https://d20adtppz83p9s.cloudfront.net/GTK/${PV}/awsvpnclient_amd64.deb -> ${P}_amd64.deb"

S="${WORKDIR}"

# AWS proprietary EULA plus bundled Electron, OpenSSL, and OpenVPN components.
LICENSE="AWS-EULA Apache-2.0 BSD GPL-2 MIT"
SLOT="0"
KEYWORDS="-* ~amd64"
REQUIRED_USE="elibc_glibc"

RESTRICT="bindist mirror strip test"

RDEPEND="
	app-accessibility/at-spi2-core
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/mesa
	net-print/cups
	sys-apps/dbus
	sys-apps/iproute2
	sys-apps/systemd
	virtual/libudev
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libdrm
	x11-libs/libnotify
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libxkbcommon
	x11-libs/libXrandr
	x11-libs/libXScrnSaver
	x11-libs/libXtst
	x11-libs/libxcb
	x11-libs/pango
"

QA_PREBUILT="opt/awsvpnclient/*"

src_unpack() {
	mkdir -p "${S}" || die
	cd "${S}" || die

	ar x "${DISTDIR}/${P}_amd64.deb" || die "Failed to extract Debian archive"
	unpack ./data.tar.gz
}

src_install() {
	systemd_newunit "${S}/etc/systemd/system/aws-client-vpn-daemon.service" \
		aws-client-vpn-daemon.service

	# Portage packages install managed files outside /etc and /usr/local.
	rm -rf "${S}/etc" "${S}/usr/local" || die
	cp -a "${S}/opt" "${ED}/" || die "Failed to install application tree"

	fperms 0750 /opt/awsvpnclient/aws-client-vpn-daemon
	fperms 0755 /opt/awsvpnclient/aws-vpn-client /opt/awsvpnclient/aws-vpn-client-agent
	fperms 0750 /opt/awsvpnclient/dns/configure-dns
	fperms 4711 /opt/awsvpnclient/chrome-sandbox

	dosym ../../opt/awsvpnclient/aws-vpn-client /usr/bin/aws-vpn-client

	local desktop="${S}/usr/share/applications/aws-vpn-client.desktop"
	sed -i \
		-e 's|^Icon=.*$|Icon=awsvpnclient|' \
		-e 's|^Categories=Network;VPN;$|Categories=Network;|' \
		"${desktop}" || die
	domenu "${desktop}"
	newicon -s 256 "${S}/opt/awsvpnclient/resources/app.png" awsvpnclient.png

	keepdir /var/log/awsvpnclient /var/lib/awsvpnclient
	fperms 0700 /var/lib/awsvpnclient
}

pkg_preinst() {
	xdg_pkg_preinst

	rm -f "${T}/awsvpnclient-legacy-enabled" "${T}/awsvpnclient-legacy-active" || die

	if [[ -d /run/systemd/system ]]; then
		if systemctl is-enabled --quiet awsvpnclient.service 2>/dev/null; then
			touch "${T}/awsvpnclient-legacy-enabled" || die
		fi
		if systemctl is-active --quiet awsvpnclient.service 2>/dev/null; then
			touch "${T}/awsvpnclient-legacy-active" || die
			systemctl stop awsvpnclient.service || die "Failed to stop legacy AWS VPN daemon"
		fi
		systemctl disable awsvpnclient.service 2>/dev/null || true
	fi

	# Remove only the generated file left behind by the pre-6.x FIPS hook.
	rm -f "${EROOT}/opt/awsvpnclient/Service/Resources/openvpn/fipsmodule.cnf" || die
}

pkg_postinst() {
	xdg_pkg_postinst
	xdg_icon_cache_update

	if [[ -d /run/systemd/system ]]; then
		systemctl daemon-reload || die
		if [[ -e ${T}/awsvpnclient-legacy-enabled ]]; then
			systemctl enable aws-client-vpn-daemon.service || die
		fi
		if [[ -e ${T}/awsvpnclient-legacy-active ]]; then
			systemctl start aws-client-vpn-daemon.service || die "Failed to start AWS VPN daemon"
		fi
	fi

	elog "Enable the daemon with: systemctl enable --now aws-client-vpn-daemon.service"
	elog "The command-line client is installed as: aws-vpn-client"
	elog "Existing profiles, preferences, and logs are preserved."
}

pkg_prerm() {
	if [[ -z ${REPLACED_BY_VERSION} && -d /run/systemd/system ]]; then
		systemctl stop aws-client-vpn-daemon.service 2>/dev/null || true
		systemctl disable aws-client-vpn-daemon.service 2>/dev/null || true
	fi
}

pkg_postrm() {
	xdg_pkg_postrm
	xdg_icon_cache_update
}
