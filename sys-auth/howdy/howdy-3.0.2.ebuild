# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit meson pam python-single-r1

DLIB_MODELS_COMMIT="fd81b6308a6a73d4ce08859eb2f4b628a21e27a2"
DLIB_MODELS_URI="https://github.com/davisking/dlib-models/raw/${DLIB_MODELS_COMMIT}"

DESCRIPTION="Windows Hello style facial authentication for Linux"
HOMEPAGE="https://github.com/boltgolt/howdy"
SRC_URI="
	https://github.com/boltgolt/howdy/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	${DLIB_MODELS_URI}/dlib_face_recognition_resnet_model_v1.dat.bz2
	${DLIB_MODELS_URI}/mmod_human_face_detector.dat.bz2
	${DLIB_MODELS_URI}/shape_predictor_5_face_landmarks.dat.bz2
"

LICENSE="MIT CC0-1.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

DEPEND="
	dev-libs/inih
	dev-libs/libevdev
	sys-libs/pam
"
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
	$(python_gen_cond_dep '
		dev-python/numpy[${PYTHON_USEDEP}]
		media-libs/opencv[python,v4l,${PYTHON_USEDEP}]
		sci-libs/dlib[python,png,${PYTHON_USEDEP}]
	')
"
BDEPEND="
	${PYTHON_DEPS}
	sys-devel/gettext
	virtual/pkgconfig
"

EMESON_SOURCE="${S}/howdy"

src_unpack() {
	unpack "${P}.tar.gz"
	mkdir -p "${WORKDIR}/dlib-data" || die
	cd "${WORKDIR}/dlib-data" || die
	unpack \
		dlib_face_recognition_resnet_model_v1.dat.bz2 \
		mmod_human_face_detector.dat.bz2 \
		shape_predictor_5_face_landmarks.dat.bz2
}

src_configure() {
	local emesonargs=(
		-Dpam_dir="$(getpam_mod_dir)"
		-Dconfig_dir=/etc/howdy
		-Ddlib_data_dir=/usr/share/dlib-data
		-Duser_models_dir=/etc/howdy/models
		-Dpython_path="${PYTHON}"
		-Dinstall_in_site_packages=false
		-Dinstall_pam_config=false
		-Dinstall_selinux_module=false
	)
	meson_src_configure
}

src_install() {
	meson_src_install

	insinto /usr/share/dlib-data
	doins "${WORKDIR}"/dlib-data/*.dat

	keepdir /etc/howdy/models
	fperms 0644 /etc/howdy/config.ini
	python_optimize "${ED}/usr/$(get_libdir)/howdy"
}

pkg_postinst() {
	elog "Configure your IR camera in /etc/howdy/config.ini (device_path),"
	elog "then enroll a face model with: howdy add"
	elog "Enable in PAM (e.g. /etc/pam.d/hyprlock) with:"
	elog "  auth sufficient pam_howdy.so"
}
