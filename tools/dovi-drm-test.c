// SPDX-License-Identifier: GPL-2.0-only
/*
 * Minimal zero-dependency Linux DRM atomic test utility for exercising
 * drm/meson's DOVI_OUTPUT_MODE and DOVI_RPU_METADATA CRTC properties on
 * Ugoos AM6B+ (Amlogic S922X-J / G12B).
 *
 * Build on target or ARM64 toolchain:
 *   cc -O2 -Wall -Wextra -Werror tools/dovi-drm-test.c -o dovi-drm-test
 *
 * Examples:
 *   ./dovi-drm-test --list
 *   ./dovi-drm-test --mode tv-led --rpu sample.rpu
 *   ./dovi-drm-test --mode lldv-yuv422 --rpu sample.rpu
 *   ./dovi-drm-test --mode off
 */

#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#include <drm/drm.h>
#include <drm/drm_mode.h>

static int xioctl(int fd, unsigned long req, void *arg)
{
	int rc;

	do {
		rc = ioctl(fd, req, arg);
	} while (rc == -1 && errno == EINTR);
	return rc;
}

static int find_crtc_and_dovi_props(int fd, uint32_t *crtc_id_out,
				    uint32_t *mode_prop_out,
				    uint32_t *rpu_prop_out,
				    bool print_info)
{
	struct drm_mode_card_res res;
	uint32_t crtcs[16];

	memset(&res, 0, sizeof(res));
	res.crtc_id_ptr = (uintptr_t)crtcs;
	res.count_crtcs = 16;
	if (xioctl(fd, DRM_IOCTL_MODE_GETRESOURCES, &res) < 0) {
		perror("DRM_IOCTL_MODE_GETRESOURCES");
		return -1;
	}

	for (uint32_t i = 0; i < res.count_crtcs && i < 16; i++) {
		struct drm_mode_obj_get_properties props;
		uint32_t prop_ids[64];
		uint64_t prop_vals[64];
		uint32_t mode_prop = 0, rpu_prop = 0;

		memset(&props, 0, sizeof(props));
		props.obj_id = crtcs[i];
		props.obj_type = DRM_MODE_OBJECT_CRTC;
		props.props_ptr = (uintptr_t)prop_ids;
		props.prop_values_ptr = (uintptr_t)prop_vals;
		props.count_props = 64;
		if (xioctl(fd, DRM_IOCTL_MODE_OBJ_GETPROPERTIES, &props) < 0)
			continue;

		for (uint32_t p = 0; p < props.count_props && p < 64; p++) {
			struct drm_mode_get_property gp;
			struct drm_mode_property_enum enums[16];

			memset(&gp, 0, sizeof(gp));
			gp.prop_id = prop_ids[p];
			gp.enum_blob_ptr = (uintptr_t)enums;
			gp.count_enum_blobs = 16;
			if (xioctl(fd, DRM_IOCTL_MODE_GETPROPERTY, &gp) < 0)
				continue;

			if (strcmp(gp.name, "DOVI_OUTPUT_MODE") == 0) {
				mode_prop = gp.prop_id;
				if (print_info) {
					printf("CRTC %u: %s (id=%u, cur=%" PRIu64 "):",
					       crtcs[i], gp.name, gp.prop_id,
					       (uint64_t)prop_vals[p]);
					for (uint32_t e = 0; e < gp.count_enum_blobs && e < 16; e++)
						printf(" %s=%" PRIu64, enums[e].name,
						       (uint64_t)enums[e].value);
					printf("\n");
				}
			} else if (strcmp(gp.name, "DOVI_RPU_METADATA") == 0) {
				rpu_prop = gp.prop_id;
				if (print_info) {
					printf("CRTC %u: %s (id=%u, blob=%" PRIu64 ")\n",
					       crtcs[i], gp.name, gp.prop_id,
					       (uint64_t)prop_vals[p]);
				}
			}
		}

		if (mode_prop && rpu_prop) {
			*crtc_id_out = crtcs[i];
			*mode_prop_out = mode_prop;
			*rpu_prop_out = rpu_prop;
			return 0;
		}
	}

	fprintf(stderr, "No CRTC exposing DOVI_OUTPUT_MODE + DOVI_RPU_METADATA found.\n");
	return -1;
}

static int parse_mode_name(const char *name, uint64_t *val)
{
	if (strcmp(name, "off") == 0) {
		*val = 0;
		return 0;
	}
	if (strcmp(name, "tv-led") == 0) {
		*val = 1;
		return 0;
	}
	if (strcmp(name, "lldv-yuv422") == 0) {
		*val = 2;
		return 0;
	}
	if (strcmp(name, "lldv-rgb444") == 0) {
		*val = 3;
		return 0;
	}
	if (strcmp(name, "hdr10") == 0) {
		*val = 4;
		return 0;
	}
	return -1;
}

int main(int argc, char **argv)
{
	const char *dev_path = "/dev/dri/card0";
	const char *mode_name = NULL;
	const char *rpu_path = NULL;
	bool list_only = false;
	bool test_only = false;

	for (int i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--device") == 0 && i + 1 < argc) {
			dev_path = argv[++i];
		} else if (strcmp(argv[i], "--mode") == 0 && i + 1 < argc) {
			mode_name = argv[++i];
		} else if (strcmp(argv[i], "--rpu") == 0 && i + 1 < argc) {
			rpu_path = argv[++i];
		} else if (strcmp(argv[i], "--list") == 0) {
			list_only = true;
		} else if (strcmp(argv[i], "--test-only") == 0) {
			test_only = true;
		} else {
			fprintf(stderr,
				"Usage: %s [--device /dev/dri/card0] --list | "
				"--mode off|tv-led|lldv-yuv422|lldv-rgb444|hdr10 "
				"[--rpu file.bin] [--test-only]\n",
				argv[0]);
			return 2;
		}
	}

	int fd = open(dev_path, O_RDWR | O_CLOEXEC);
	if (fd < 0) {
		perror(dev_path);
		return 1;
	}

	struct drm_set_client_cap cap = { DRM_CLIENT_CAP_ATOMIC, 1 };
	if (xioctl(fd, DRM_IOCTL_SET_CLIENT_CAP, &cap) < 0) {
		perror("DRM_CLIENT_CAP_ATOMIC");
		close(fd);
		return 1;
	}

	uint32_t crtc_id = 0, mode_prop = 0, rpu_prop = 0;
	if (find_crtc_and_dovi_props(fd, &crtc_id, &mode_prop, &rpu_prop,
				     list_only || !mode_name) < 0) {
		close(fd);
		return 1;
	}

	if (list_only || !mode_name) {
		close(fd);
		return 0;
	}

	uint64_t mode_val = 0;
	if (parse_mode_name(mode_name, &mode_val) < 0) {
		fprintf(stderr, "Unknown mode '%s'\n", mode_name);
		close(fd);
		return 2;
	}

	uint32_t blob_id = 0;
	if (rpu_path) {
		uint8_t buf[4096];
		FILE *fp = fopen(rpu_path, "rb");
		if (!fp) {
			perror(rpu_path);
			close(fd);
			return 1;
		}
		size_t n = fread(buf, 1, sizeof(buf), fp);
		fclose(fp);
		if (n == 0) {
			fprintf(stderr, "Empty RPU file %s\n", rpu_path);
			close(fd);
			return 1;
		}

		struct drm_mode_create_blob cb;
		memset(&cb, 0, sizeof(cb));
		cb.data = (uintptr_t)buf;
		cb.length = (uint32_t)n;
		if (xioctl(fd, DRM_IOCTL_MODE_CREATEPROPBLOB, &cb) < 0) {
			perror("DRM_IOCTL_MODE_CREATEPROPBLOB");
			close(fd);
			return 1;
		}
		blob_id = cb.blob_id;
	}

	uint32_t objs[1] = { crtc_id };
	uint32_t count_props[1] = { 2 };
	uint32_t props[2] = { mode_prop, rpu_prop };
	uint64_t vals[2] = { mode_val, blob_id };

	struct drm_mode_atomic atomic;
	memset(&atomic, 0, sizeof(atomic));
	atomic.flags = DRM_MODE_ATOMIC_ALLOW_MODESET |
		       (test_only ? DRM_MODE_ATOMIC_TEST_ONLY : 0);
	atomic.count_objs = 1;
	atomic.objs_ptr = (uintptr_t)objs;
	atomic.count_props_ptr = (uintptr_t)count_props;
	atomic.props_ptr = (uintptr_t)props;
	atomic.prop_values_ptr = (uintptr_t)vals;

	int rc = xioctl(fd, DRM_IOCTL_MODE_ATOMIC, &atomic);
	if (rc < 0)
		perror("DRM_IOCTL_MODE_ATOMIC");
	else
		printf("OK: CRTC %u DOVI_OUTPUT_MODE=%s (%" PRIu64 ") blob=%u%s\n",
		       crtc_id, mode_name, mode_val, blob_id,
		       test_only ? " [TEST_ONLY]" : "");

	if (blob_id) {
		struct drm_mode_destroy_blob db = { .blob_id = blob_id };
		xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
	}

	close(fd);
	return rc < 0 ? 1 : 0;
}
