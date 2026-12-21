# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop unpacker xdg

DESCRIPTION="Anthropic's desktop application for Claude.ai (Electron)"
HOMEPAGE="https://claude.ai/download"
SRC_URI="${PN}_${PV}_amd64.deb"
S="${WORKDIR}"

# all-rights-reserved: the app itself (Debian copyright says
# "Proprietary"). MIT: Electron. Apache-2.0 BSD: bundled virtiofsd.
LICENSE="all-rights-reserved Apache-2.0 BSD MIT"
SLOT="0"
KEYWORDS="~amd64"

# fetch: the .deb is downloaded from claude.ai with no stable versioned
# URL, and the app is proprietary. strip: prebuilt vendor binaries.
RESTRICT="bindist fetch mirror strip"

# From readelf NEEDED on the claude-desktop binary, plus the runtime
# (dlopen/exec) deps listed in the .deb's Depends: libnotify, libsecret,
# libXtst, pipewire, xdg-utils, xdg-desktop-portal.
RDEPEND="
	app-accessibility/at-spi2-core:2
	app-crypt/libsecret
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/mesa[gbm(+)]
	media-video/pipewire
	net-print/cups
	sys-apps/dbus
	sys-apps/xdg-desktop-portal
	virtual/libudev
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/libdrm
	x11-libs/libnotify
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="opt/${PN}/*"

pkg_nofetch() {
	einfo "Download the Linux .deb (x64) from"
	einfo "    ${HOMEPAGE}"
	einfo "and save it in your DISTDIR as"
	einfo "    ${SRC_URI}"
}

src_install() {
	local app=usr/lib/${PN}

	# The app finds its resources relative to /proc/self/exe, so it
	# moves from upstream's /usr/lib/claude-desktop to /opt as-is.
	# cp -a keeps the executable bits that doins would drop.
	dodir /opt
	cp -a "${app}" "${ED}/opt/${PN}" || die

	# Chromium's setuid sandbox helper, needed when unprivileged user
	# namespaces are unavailable.
	fperms 4711 /opt/${PN}/chrome-sandbox

	dosym -r /opt/${PN}/${PN} /usr/bin/${PN}

	# Upstream's postinst links /usr/bin/ccd (terminal launcher) only
	# when the build ships resources/bin/ccd; this one does not yet.
	if [[ -e ${app}/resources/bin/ccd ]]; then
		dosym -r /opt/${PN}/resources/bin/ccd /usr/bin/ccd
	fi

	# .mcpb/.dxt/.skill types, which upstream's postinst copies in.
	insinto /usr/share/mime/packages
	doins "${app}/resources/linux-mime/com.anthropic.Claude.xml"

	domenu usr/share/applications/com.anthropic.Claude.desktop
	insinto /usr/share/icons
	doins -r usr/share/icons/hicolor
	doicon usr/share/pixmaps/${PN}.png

	dodoc usr/share/doc/${PN}/copyright

	# Not carried over from upstream's postinst: the AppArmor profile,
	# the apt repo and unattended-upgrades setup (updates come from
	# bumping this ebuild instead), and the GNOME Shell search provider.
}

pkg_postinst() {
	xdg_pkg_postinst

	elog "Claude Desktop does not update itself when installed this way."
	elog "To upgrade, copy this ebuild to the new version and re-emerge."
}
