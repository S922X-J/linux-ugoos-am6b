// SPDX-License-Identifier: GPL-2.0-only
/*
 * am6b-hw-probe - Non-visual mainline Linux hardware probe for Ugoos AM6B+
 *
 * Verifies DRM planes/AFBC modifiers (OSD1, VD1, VD2), Panfrost Mali-G52 GPU
 * allocation/mmap, V4L2 meson-vdec formats (including 10-bit AM10/AM21 FBC),
 * and HDMI CEC physical address discovery.
 */

#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <linux/videodev2.h>
#include <linux/cec.h>
#include <drm/drm.h>
#include <drm/drm_mode.h>
#include <drm/drm_fourcc.h>
#include <drm/panfrost_drm.h>

static void fourcc_str(uint32_t f, char out[5])
{
	out[0] = (char)(f & 0xff);
	out[1] = (char)((f >> 8) & 0xff);
	out[2] = (char)((f >> 16) & 0xff);
	out[3] = (char)((f >> 24) & 0xff);
	out[4] = '\0';
}

static int probe_drm_planes(const char *path)
{
	struct drm_set_client_cap cap = { DRM_CLIENT_CAP_UNIVERSAL_PLANES, 1 };
	struct drm_mode_get_plane_res pres = { 0 };
	uint32_t *pids;
	int fd, rc = 0;

	printf("=== DRM PLANES & IN_FORMATS (%s) ===\n", path);
	fd = open(path, O_RDWR | O_CLOEXEC);
	if (fd < 0) {
		perror(path);
		return 1;
	}
	ioctl(fd, DRM_IOCTL_SET_CLIENT_CAP, &cap);
	cap.capability = DRM_CLIENT_CAP_ATOMIC;
	if (ioctl(fd, DRM_IOCTL_SET_CLIENT_CAP, &cap) < 0) {
		perror("DRM_CLIENT_CAP_ATOMIC");
		close(fd);
		return 1;
	}

	if (ioctl(fd, DRM_IOCTL_MODE_GETPLANERESOURCES, &pres) < 0) {
		perror("GETPLANERESOURCES");
		close(fd);
		return 1;
	}
	pids = calloc(pres.count_planes, sizeof(*pids));
	if (!pids) {
		close(fd);
		return 1;
	}
	pres.plane_id_ptr = (uint64_t)(uintptr_t)pids;
	ioctl(fd, DRM_IOCTL_MODE_GETPLANERESOURCES, &pres);

	if (pres.count_planes < 3)
		rc = 1;

	for (uint32_t i = 0; i < pres.count_planes; i++) {
		struct drm_mode_get_plane gp = { .plane_id = pids[i] };
		uint32_t *fmts;
		struct drm_mode_obj_get_properties props = {
			.obj_id = pids[i],
			.obj_type = DRM_MODE_OBJECT_PLANE,
		};
		uint32_t *pr_ids;
		uint64_t *pr_vals;

		ioctl(fd, DRM_IOCTL_MODE_GETPLANE, &gp);
		fmts = calloc(gp.count_format_types, sizeof(*fmts));
		gp.format_type_ptr = (uint64_t)(uintptr_t)fmts;
		ioctl(fd, DRM_IOCTL_MODE_GETPLANE, &gp);

		printf("Plane %u (crtcs=0x%x, %u formats):",
		       gp.plane_id, gp.possible_crtcs, gp.count_format_types);
		for (uint32_t j = 0; j < gp.count_format_types; j++) {
			char s[5];
			fourcc_str(fmts[j], s);
			printf(" %s", s);
		}
		printf("\n");

		ioctl(fd, DRM_IOCTL_MODE_OBJ_GETPROPERTIES, &props);
		pr_ids = calloc(props.count_props, sizeof(*pr_ids));
		pr_vals = calloc(props.count_props, sizeof(*pr_vals));
		props.props_ptr = (uint64_t)(uintptr_t)pr_ids;
		props.prop_values_ptr = (uint64_t)(uintptr_t)pr_vals;
		ioctl(fd, DRM_IOCTL_MODE_OBJ_GETPROPERTIES, &props);
		for (uint32_t p = 0; p < props.count_props; p++) {
			struct drm_mode_get_property gp2 = { .prop_id = pr_ids[p] };

			ioctl(fd, DRM_IOCTL_MODE_GETPROPERTY, &gp2);
			if (strcmp(gp2.name, "type") == 0) {
				printf("  type=%llu\n",
				       (unsigned long long)pr_vals[p]);
			} else if (strcmp(gp2.name, "IN_FORMATS") == 0 && pr_vals[p]) {
				struct drm_mode_get_blob blob = {
					.blob_id = (uint32_t)pr_vals[p],
				};
				uint8_t *buf;

				ioctl(fd, DRM_IOCTL_MODE_GETPROPBLOB, &blob);
				buf = calloc(1, blob.length);
				blob.data = (uint64_t)(uintptr_t)buf;
				if (buf && ioctl(fd, DRM_IOCTL_MODE_GETPROPBLOB, &blob) == 0) {
					struct drm_format_modifier_blob *hdr = (void *)buf;
					uint32_t *bfmts = (uint32_t *)(buf + hdr->formats_offset);
					struct drm_format_modifier *bmods =
						(struct drm_format_modifier *)(buf + hdr->modifiers_offset);

					printf("  IN_FORMATS: %u fmts, %u modifiers:\n",
					       hdr->count_formats, hdr->count_modifiers);
					for (uint32_t m = 0; m < hdr->count_modifiers; m++) {
						printf("    mod=0x%016llx fmts:",
						       (unsigned long long)bmods[m].modifier);
						for (uint32_t b = 0; b < 64 &&
						     (bmods[m].offset + b) < hdr->count_formats; b++) {
							if (bmods[m].formats & (1ULL << b)) {
								char s[5];
								fourcc_str(bfmts[bmods[m].offset + b], s);
								printf(" %s", s);
							}
						}
						printf("\n");
					}
				}
				free(buf);
			}
		}
		free(pr_ids);
		free(pr_vals);
		free(fmts);
	}
	free(pids);
	close(fd);
	return rc;
}

static int probe_panfrost(const char *path)
{
	char name[64] = { 0 }, date[64] = { 0 }, desc[128] = { 0 };
	struct drm_version v = {
		.name_len = sizeof(name) - 1, .name = name,
		.date_len = sizeof(date) - 1, .date = date,
		.desc_len = sizeof(desc) - 1, .desc = desc,
	};
	struct drm_panfrost_create_bo bo = { .size = 65536, .flags = 0 };
	const char *pnames[] = {
		"GPU_PROD_ID", "GPU_REVISION", "SHADER_PRESENT", "TILER_PRESENT",
		"L2_PRESENT", "STACK_PRESENT", "AS_PRESENT", "JS_PRESENT",
		"L2_FEATURES", "CORE_FEATURES", "TILER_FEATURES", "MEM_FEATURES",
		"MMU_FEATURES", "THREAD_FEATURES",
	};
	int fd, rc = 1;

	printf("=== PANFROST GPU (%s) ===\n", path);
	fd = open(path, O_RDWR | O_CLOEXEC);
	if (fd < 0) {
		perror(path);
		return 1;
	}
	if (ioctl(fd, DRM_IOCTL_VERSION, &v) == 0)
		printf("driver=%s v%d.%d.%d (%s) desc=%s\n",
		       name, v.version_major, v.version_minor,
		       v.version_patchlevel, date, desc);

	for (int i = 0; i < 14; i++) {
		struct drm_panfrost_get_param gp = { .param = i };
		if (ioctl(fd, DRM_IOCTL_PANFROST_GET_PARAM, &gp) == 0)
			printf("  %-16s = 0x%llx\n", pnames[i],
			       (unsigned long long)gp.value);
	}
	if (ioctl(fd, DRM_IOCTL_PANFROST_CREATE_BO, &bo) == 0) {
		struct drm_panfrost_mmap_bo mbo = { .handle = bo.handle };
		struct drm_gem_close gc = { .handle = bo.handle };

		printf("  CREATE_BO(64KiB): OK handle=%u offset=0x%llx\n",
		       bo.handle, (unsigned long long)bo.offset);
		if (ioctl(fd, DRM_IOCTL_PANFROST_MMAP_BO, &mbo) == 0) {
			void *p = mmap(NULL, 65536, PROT_READ | PROT_WRITE,
				       MAP_SHARED, fd, mbo.offset);
			if (p != MAP_FAILED) {
				memset(p, 0x5a, 4096);
				printf("  MMAP_BO + R/W:    OK (byte0=0x%02x)\n",
				       ((uint8_t *)p)[0]);
				if (((uint8_t *)p)[0] == 0x5a)
					rc = 0;
				munmap(p, 65536);
			} else {
				perror("  mmap bo");
			}
		} else {
			perror("  MMAP_BO");
		}
		ioctl(fd, DRM_IOCTL_GEM_CLOSE, &gc);
	} else {
		perror("  CREATE_BO");
	}
	close(fd);
	return rc;
}

static int probe_vdec(const char *path)
{
	struct v4l2_capability cap = { 0 };
	struct v4l2_format ofmt = { 0 };
	struct v4l2_selection sel = {
		.type = V4L2_BUF_TYPE_VIDEO_CAPTURE,
		.target = V4L2_SEL_TGT_COMPOSE,
	};
	int fd, has_am10 = 0;

	printf("=== V4L2 MESON-VDEC (%s) ===\n", path);
	fd = open(path, O_RDWR | O_NONBLOCK);
	if (fd < 0) {
		perror(path);
		return 1;
	}
	if (ioctl(fd, VIDIOC_QUERYCAP, &cap) == 0)
		printf("driver=%s card=%s bus=%s caps=0x%x dev_caps=0x%x\n",
		       cap.driver, cap.card, cap.bus_info,
		       cap.capabilities, cap.device_caps);

	printf("OUTPUT_MPLANE formats:");
	for (uint32_t i = 0; ; i++) {
		struct v4l2_fmtdesc fm = {
			.index = i,
			.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE,
		};
		char s[5];
		if (ioctl(fd, VIDIOC_ENUM_FMT, &fm) < 0)
			break;
		fourcc_str(fm.pixelformat, s);
		printf(" %s(%s)", s, fm.description);
	}
	printf("\n");

	ofmt.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE;
	ofmt.fmt.pix_mp.width = 3840;
	ofmt.fmt.pix_mp.height = 2160;
	ofmt.fmt.pix_mp.pixelformat = V4L2_PIX_FMT_HEVC;
	ofmt.fmt.pix_mp.num_planes = 1;
	if (ioctl(fd, VIDIOC_S_FMT, &ofmt) == 0)
		printf("S_FMT OUTPUT HEVC 3840x2160: OK (%ux%u size=%u)\n",
		       ofmt.fmt.pix_mp.width, ofmt.fmt.pix_mp.height,
		       ofmt.fmt.pix_mp.plane_fmt[0].sizeimage);
	else
		perror("S_FMT OUTPUT HEVC");

	printf("CAPTURE_MPLANE formats (under HEVC):");
	for (uint32_t i = 0; ; i++) {
		struct v4l2_fmtdesc fm = {
			.index = i,
			.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE,
		};
		char s[5];
		if (ioctl(fd, VIDIOC_ENUM_FMT, &fm) < 0)
			break;
		fourcc_str(fm.pixelformat, s);
		if (strcmp(s, "AM10") == 0)
			has_am10 = 1;
		printf(" %s(%s)", s, fm.description);
	}
	printf("\n");

	for (uint32_t i = 0; ; i++) {
		struct v4l2_fmtdesc fm = {
			.index = i,
			.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE,
		};
		struct v4l2_format cfmt = { 0 };
		if (ioctl(fd, VIDIOC_ENUM_FMT, &fm) < 0)
			break;
		cfmt.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
		cfmt.fmt.pix_mp.width = 3840;
		cfmt.fmt.pix_mp.height = 2160;
		cfmt.fmt.pix_mp.pixelformat = fm.pixelformat;
		if (ioctl(fd, VIDIOC_TRY_FMT, &cfmt) == 0) {
			char s[5];
			fourcc_str(cfmt.fmt.pix_mp.pixelformat, s);
			printf("  TRY_FMT CAPTURE %s 3840x2160: planes=%u p0=%u p1=%u\n",
			       s, cfmt.fmt.pix_mp.num_planes,
			       cfmt.fmt.pix_mp.plane_fmt[0].sizeimage,
			       cfmt.fmt.pix_mp.num_planes > 1 ?
			       cfmt.fmt.pix_mp.plane_fmt[1].sizeimage : 0);
		}
	}
	if (ioctl(fd, VIDIOC_G_SELECTION, &sel) == 0)
		printf("  G_SELECTION COMPOSE: %ux%u @ (%d,%d)\n",
		       sel.r.width, sel.r.height, sel.r.left, sel.r.top);
	else
		printf("  G_SELECTION COMPOSE: %s\n", strerror(errno));
	close(fd);
	return has_am10 ? 0 : 1;
}

static int probe_cec(const char *path)
{
	struct cec_caps caps = { 0 };
	uint16_t pa = 0xffff;
	int fd;

	printf("=== HDMI CEC (%s) ===\n", path);
	fd = open(path, O_RDWR | O_NONBLOCK);
	if (fd < 0) {
		perror(path);
		return 1;
	}
	if (ioctl(fd, CEC_ADAP_G_CAPS, &caps) == 0)
		printf("driver=%s name=%s caps=0x%x avail_log=%u\n",
		       caps.driver, caps.name, caps.capabilities,
		       caps.available_log_addrs);
	if (ioctl(fd, CEC_ADAP_G_PHYS_ADDR, &pa) == 0)
		printf("phys_addr=%x.%x.%x.%x\n",
		       (pa >> 12) & 0xf, (pa >> 8) & 0xf,
		       (pa >> 4) & 0xf, pa & 0xf);
	close(fd);
	return 0;
}

int main(int argc, char **argv)
{
	const char *drm_card = "/dev/dri/card1";
	const char *render_dev = "/dev/dri/renderD128";
	const char *vdec_dev = "/dev/video0";
	const char *cec_dev = "/dev/cec0";
	int rc = 0;

	for (int i = 1; i + 1 < argc; i += 2) {
		if (strcmp(argv[i], "--drm") == 0)
			drm_card = argv[i + 1];
		else if (strcmp(argv[i], "--render") == 0)
			render_dev = argv[i + 1];
		else if (strcmp(argv[i], "--vdec") == 0)
			vdec_dev = argv[i + 1];
		else if (strcmp(argv[i], "--cec") == 0)
			cec_dev = argv[i + 1];
	}

	rc |= probe_drm_planes(drm_card);
	rc |= probe_panfrost(render_dev);
	rc |= probe_vdec(vdec_dev);
	rc |= probe_cec(cec_dev);
	return rc;
}
