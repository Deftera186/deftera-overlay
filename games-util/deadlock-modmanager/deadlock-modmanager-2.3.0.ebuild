# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop flag-o-matic xdg

DESCRIPTION="Mod manager for Valve's Deadlock (Tauri + Rust)"
HOMEPAGE="https://github.com/deadlock-mod-manager/deadlock-mod-manager"
SRC_URI="
	https://github.com/deadlock-mod-manager/deadlock-mod-manager/archive/refs/tags/v${PV}.tar.gz
		-> ${P}.tar.gz
"
S="${WORKDIR}/deadlock-mod-manager-${PV}/apps/desktop"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="~amd64"

# pnpm and Cargo fetch dependencies during the build.
RESTRICT="mirror network-sandbox"

RDEPEND="
	app-arch/bzip2
	dev-db/sqlite
	dev-libs/glib:2
	dev-libs/openssl:=
	dev-util/desktop-file-utils
	llvm-runtimes/libcxx
	net-libs/libsoup:3.0
	net-libs/webkit-gtk:4.1
	x11-libs/cairo
	x11-libs/gdk-pixbuf
	x11-libs/gtk+:3
	x11-libs/pango
	x11-misc/xdg-utils
"
BDEPEND="
	|| (
		>=dev-lang/rust-1.85.0
		>=dev-lang/rust-bin-1.85.0
	)
	dev-lang/nasm
	dev-lang/perl
	dev-libs/protobuf
	llvm-core/clang
	llvm-runtimes/libcxx
	>=net-libs/nodejs-24.22.1
	>=sys-apps/pnpm-bin-11.18.0
	virtual/pkgconfig
"

pkg_setup() {
	filter-lto
	filter-flags -ffat-lto-objects
	filter-ldflags '-flto*'
}

src_compile() {
	export VITE_API_URL="https://api.deadlockmods.app"
	export VITE_WEB_URL="https://deadlockmods.app"
	export VITE_AUTH_URL="https://auth.deadlockmods.app"
	export CARGO_HOME="${T}/cargo"
	export CARGO_PROFILE_RELEASE_LTO=false
	export CARGO_PROFILE_RELEASE_STRIP=false

	# unrar_sys emits libc++ ABI references even when compiled with GCC.
	export CC=gcc
	export CXX=g++

	export ZSTD_SYS_USE_PKG_CONFIG=0
	unset ZSTD_LIB_DIR
	export UNRAR_SYS_STATIC=1
	export UNRAR_SYS_FORCE_VENDOR=1
	unset UNRAR_LIB_DIR

	pnpm install --frozen-lockfile || die "pnpm install failed"
	pnpm ui:build || die "frontend build failed"

	cd src-tauri || die

	# Link only the leaf binary against native archives missed by rust-lld.
	cargo rustc --release --locked --features "tauri/custom-protocol plugins" \
		--bin deadlock-mod-manager -- \
		-C link-arg=-fuse-ld=bfd \
		-C link-arg=-lbz2 \
		-C link-arg=-lsqlite3 \
		-C link-arg=-lring_core_0_17_14_ \
		-C link-arg=-lunrar \
		-C link-arg=-lmeshopt_cpp \
		-C link-arg=-lwasmtime-helpers \
		-C link-arg=-laws_lc_0_46_0_crypto \
		-C link-arg=-lc++ \
		-C link-arg=-lgcc \
		|| die "cargo rustc failed"

	[[ -x ../target/release/deadlock-mod-manager ]] \
		|| die "binary not produced at expected path"
}

src_install() {
	newbin target/release/deadlock-mod-manager deadlock-modmanager

	newicon -s 32 src-tauri/icons/32x32.png deadlock-modmanager.png
	newicon -s 128 src-tauri/icons/128x128.png deadlock-modmanager.png
	newicon -s 256 src-tauri/icons/128x128@2x.png deadlock-modmanager.png

	domenu "${FILESDIR}/deadlock-modmanager.desktop"

	dodoc ../../README.md
}
