// SPDX-License-Identifier: GPL-2.0-only
/*
 * Minimal zero-dependency Linux DRM atomic test utility for exercising
 * drm/meson's DOVI_OUTPUT_MODE, DOVI_RPU_METADATA, and HDR10PLUS_METADATA
 * CRTC properties on Ugoos AM6B+ (Amlogic S922X-J / G12B).
 *
 * Build on target or ARM64 toolchain:
 *   cc -std=c11 -O2 -Wall -Wextra -Werror tools/dovi-drm-test.c -o dovi-drm-test
 *
 * Examples:
 *   ./dovi-drm-test --list
 *   ./dovi-drm-test --mode tv-led --rpu sample.rpu --event
 *   ./dovi-drm-test --mode lldv-yuv422 --rpu sample.rpu
 *   ./dovi-drm-test --mode off
 *   ./dovi-drm-test --hdr10plus sample --event
 *   ./dovi-drm-test --hdr10plus off
 */

#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#include <drm/drm.h>
#include <drm/drm_mode.h>

#define MAX_MODE_ENUMS       16
#define MAX_RPU_BYTES        4096
#define HDR10PLUS_BLOB_BYTES 27

struct dovi_crtc_info {
	uint32_t crtc_id;
	uint32_t mode_prop;
	uint32_t rpu_prop;
	uint32_t hdr10plus_prop;
	struct drm_mode_property_enum mode_enums[MAX_MODE_ENUMS];
	uint32_t mode_enum_count;
};

static int xioctl(int fd, unsigned long req, void *arg)
{
	int rc;

	do {
		rc = ioctl(fd, req, arg);
	} while (rc == -1 && errno == EINTR);
	return rc;
}

static int find_crtc_and_dovi_props(int fd, struct dovi_crtc_info *info,
				    bool print_info)
{
	struct drm_mode_card_res res;
	uint32_t crtcs[16];

	memset(info, 0, sizeof(*info));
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
		uint32_t mode_prop = 0, rpu_prop = 0, hdr10plus_prop = 0;
		struct drm_mode_property_enum saved_enums[MAX_MODE_ENUMS];
		uint32_t saved_enum_count = 0;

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
			struct drm_mode_property_enum enums[MAX_MODE_ENUMS];

			memset(&gp, 0, sizeof(gp));
			gp.prop_id = prop_ids[p];
			gp.enum_blob_ptr = (uintptr_t)enums;
			gp.count_enum_blobs = MAX_MODE_ENUMS;
			if (xioctl(fd, DRM_IOCTL_MODE_GETPROPERTY, &gp) < 0)
				continue;

			if (strcmp(gp.name, "DOVI_OUTPUT_MODE") == 0) {
				mode_prop = gp.prop_id;
				saved_enum_count = gp.count_enum_blobs < MAX_MODE_ENUMS ?
						   gp.count_enum_blobs : MAX_MODE_ENUMS;
				memcpy(saved_enums, enums,
				       saved_enum_count * sizeof(enums[0]));
				if (print_info) {
					printf("CRTC %u: %s (id=%u, cur=%" PRIu64 "):",
					       crtcs[i], gp.name, gp.prop_id,
					       (uint64_t)prop_vals[p]);
					for (uint32_t e = 0; e < saved_enum_count; e++)
						printf(" %s=%" PRIu64, saved_enums[e].name,
						       (uint64_t)saved_enums[e].value);
					printf("\n");
				}
			} else if (strcmp(gp.name, "DOVI_RPU_METADATA") == 0) {
				rpu_prop = gp.prop_id;
				if (print_info) {
					printf("CRTC %u: %s (id=%u, blob=%" PRIu64 ")\n",
					       crtcs[i], gp.name, gp.prop_id,
					       (uint64_t)prop_vals[p]);
				}
			} else if (strcmp(gp.name, "HDR10PLUS_METADATA") == 0) {
				hdr10plus_prop = gp.prop_id;
				if (print_info) {
					printf("CRTC %u: %s (id=%u, blob=%" PRIu64 ")\n",
					       crtcs[i], gp.name, gp.prop_id,
					       (uint64_t)prop_vals[p]);
				}
			}
		}

		if ((mode_prop && rpu_prop) || hdr10plus_prop) {
			info->crtc_id = crtcs[i];
			info->mode_prop = mode_prop;
			info->rpu_prop = rpu_prop;
			info->hdr10plus_prop = hdr10plus_prop;
			info->mode_enum_count = saved_enum_count;
			memcpy(info->mode_enums, saved_enums,
			       saved_enum_count * sizeof(saved_enums[0]));
			return 0;
		}
	}

	fprintf(stderr, "No CRTC exposing DOVI_* or HDR10PLUS_METADATA found.\n");
	return -1;
}

static int resolve_mode_name(const struct dovi_crtc_info *info,
			     const char *name, uint64_t *val)
{
	for (uint32_t e = 0; e < info->mode_enum_count; e++) {
		if (strcmp(info->mode_enums[e].name, name) == 0) {
			*val = info->mode_enums[e].value;
			return 0;
		}
	}
	return -1;
}

static int wait_for_flip_event(int fd)
{
	struct pollfd pfd = { .fd = fd, .events = POLLIN };
	uint8_t evbuf[1024];
	int prc;

	do {
		prc = poll(&pfd, 1, 2000);
	} while (prc < 0 && errno == EINTR);

	if (prc < 0) {
		perror("poll(DRM_EVENT_FLIP_COMPLETE)");
		return -1;
	}
	if (prc == 0) {
		fprintf(stderr, "Timed out waiting for DRM_EVENT_FLIP_COMPLETE\n");
		return -1;
	}

	ssize_t len = read(fd, evbuf, sizeof(evbuf));
	if (len < (ssize_t)sizeof(struct drm_event)) {
		perror("read(drm_event)");
		return -1;
	}

	ssize_t off = 0;
	while (off + (ssize_t)sizeof(struct drm_event) <= len) {
		const struct drm_event *ev = (const struct drm_event *)(evbuf + off);

		if (ev->length < sizeof(*ev) || off + (ssize_t)ev->length > len)
			break;
		if (ev->type == DRM_EVENT_FLIP_COMPLETE &&
		    ev->length >= sizeof(struct drm_event_vblank)) {
			const struct drm_event_vblank *vb =
				(const struct drm_event_vblank *)ev;

			printf("VBLANK event: seq=%u ts=%u.%06u\n",
			       vb->sequence, vb->tv_sec, vb->tv_usec);
			return 0;
		}
		off += (ssize_t)ev->length;
	}

	fprintf(stderr, "Did not receive DRM_EVENT_FLIP_COMPLETE\n");
	return -1;
}

int main(int argc, char **argv)
{
	const char *dev_path = "/dev/dri/card0";
	const char *mode_name = NULL;
	const char *rpu_path = NULL;
	const char *hdr10plus_arg = NULL;
	bool list_only = false;
	bool test_only = false;
	bool want_event = false;

	for (int i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--device") == 0 && i + 1 < argc) {
			dev_path = argv[++i];
		} else if (strcmp(argv[i], "--mode") == 0 && i + 1 < argc) {
			mode_name = argv[++i];
		} else if (strcmp(argv[i], "--rpu") == 0 && i + 1 < argc) {
			rpu_path = argv[++i];
		} else if (strcmp(argv[i], "--hdr10plus") == 0 && i + 1 < argc) {
			hdr10plus_arg = argv[++i];
		} else if (strcmp(argv[i], "--list") == 0) {
			list_only = true;
		} else if (strcmp(argv[i], "--test-only") == 0) {
			test_only = true;
		} else if (strcmp(argv[i], "--event") == 0) {
			want_event = true;
		} else {
			fprintf(stderr,
				"Usage: %s [--device /dev/dri/card0] --list | "
				"[--mode off|tv-led|lldv-yuv422|lldv-rgb444|hdr10] "
				"[--rpu file.bin] [--hdr10plus sample|off|file.bin] "
				"[--test-only] [--event]\n",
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

	bool do_list = list_only || (!mode_name && !hdr10plus_arg);
	struct dovi_crtc_info info;
	if (find_crtc_and_dovi_props(fd, &info, do_list) < 0) {
		close(fd);
		return 1;
	}

	if (do_list) {
		close(fd);
		return 0;
	}

	uint64_t mode_val = 0;
	if (mode_name) {
		if (!info.mode_prop || !info.rpu_prop) {
			fprintf(stderr, "CRTC %u does not expose DOVI_* properties\n",
				info.crtc_id);
			close(fd);
			return 1;
		}
		if (resolve_mode_name(&info, mode_name, &mode_val) < 0) {
			fprintf(stderr, "Unknown mode '%s' (available:", mode_name);
			for (uint32_t e = 0; e < info.mode_enum_count; e++)
				fprintf(stderr, " %s", info.mode_enums[e].name);
			fprintf(stderr, ")\n");
			close(fd);
			return 2;
		}
	}

	uint32_t blob_id = 0;
	if (rpu_path) {
		uint8_t buf[MAX_RPU_BYTES];
		FILE *fp = fopen(rpu_path, "rb");
		if (!fp) {
			perror(rpu_path);
			close(fd);
			return 1;
		}
		size_t n = fread(buf, 1, sizeof(buf), fp);
		bool read_err = ferror(fp) != 0;
		bool too_large = (!read_err && n == sizeof(buf) && fgetc(fp) != EOF);
		fclose(fp);

		if (read_err) {
			fprintf(stderr, "Failed reading RPU file %s\n", rpu_path);
			close(fd);
			return 1;
		}
		if (too_large) {
			fprintf(stderr, "RPU file %s exceeds maximum size of %u bytes\n",
				rpu_path, MAX_RPU_BYTES);
			close(fd);
			return 1;
		}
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

	uint32_t hdr10plus_blob_id = 0;
	if (hdr10plus_arg) {
		if (!info.hdr10plus_prop) {
			fprintf(stderr, "CRTC %u does not expose HDR10PLUS_METADATA\n",
				info.crtc_id);
			if (blob_id) {
				struct drm_mode_destroy_blob db = { .blob_id = blob_id };
				xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
			}
			close(fd);
			return 1;
		}
		if (strcmp(hdr10plus_arg, "off") != 0) {
			/* Valid 27-byte ST 2094-40 App Ver 1 VSIF payload (PB1..PB27) */
			uint8_t hp[HDR10PLUS_BLOB_BYTES] = {
				0x8b, 0x84, 0x90, /* IEEE OUI 0x90848b (HDR10+) */
				0x58,             /* app_ver=1, target_max_lum=12 (384 nits) */
				0x14,             /* average_maxrgb = 320 nits */
				0x04, 0x08, 0x10, 0x18, 0x24, 0x32, 0x44, 0x58, 0x70,
				0x52, 0x40, 0x80, /* 5 Bezier anchors, knee_x/knee_y */
				0x20, 0x40, 0x60, 0x80, 0xa0, 0x00, 0x00, 0x00, 0x00,
				0x00              /* flags */
			};
			if (strcmp(hdr10plus_arg, "sample") != 0) {
				FILE *fp = fopen(hdr10plus_arg, "rb");
				if (!fp) {
					perror(hdr10plus_arg);
					if (blob_id) {
						struct drm_mode_destroy_blob db = { .blob_id = blob_id };
						xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
					}
					close(fd);
					return 1;
				}
				size_t n = fread(hp, 1, sizeof(hp), fp);
				bool err = ferror(fp) != 0 || n != sizeof(hp) || fgetc(fp) != EOF;
				fclose(fp);
				if (err) {
					fprintf(stderr, "HDR10+ file %s must be exactly %u bytes\n",
						hdr10plus_arg, HDR10PLUS_BLOB_BYTES);
					if (blob_id) {
						struct drm_mode_destroy_blob db = { .blob_id = blob_id };
						xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
					}
					close(fd);
					return 1;
				}
			}

			struct drm_mode_create_blob cb;
			memset(&cb, 0, sizeof(cb));
			cb.data = (uintptr_t)hp;
			cb.length = sizeof(hp);
			if (xioctl(fd, DRM_IOCTL_MODE_CREATEPROPBLOB, &cb) < 0) {
				perror("DRM_IOCTL_MODE_CREATEPROPBLOB(hdr10plus)");
				if (blob_id) {
					struct drm_mode_destroy_blob db = { .blob_id = blob_id };
					xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
				}
				close(fd);
				return 1;
			}
			hdr10plus_blob_id = cb.blob_id;
		}
	}

	uint32_t objs[1] = { info.crtc_id };
	uint32_t props[3];
	uint64_t vals[3];
	uint32_t nprops = 0;

	if (mode_name) {
		props[nprops] = info.mode_prop;
		vals[nprops++] = mode_val;
		props[nprops] = info.rpu_prop;
		vals[nprops++] = blob_id;
	}
	if (hdr10plus_arg) {
		props[nprops] = info.hdr10plus_prop;
		vals[nprops++] = hdr10plus_blob_id;
	}

	uint32_t count_props[1] = { nprops };
	struct drm_mode_atomic atomic;
	memset(&atomic, 0, sizeof(atomic));
	atomic.flags = (mode_name ? DRM_MODE_ATOMIC_ALLOW_MODESET : 0) |
		       (test_only ? DRM_MODE_ATOMIC_TEST_ONLY : 0) |
		       ((want_event && !test_only) ? DRM_MODE_PAGE_FLIP_EVENT : 0);
	atomic.count_objs = 1;
	atomic.objs_ptr = (uintptr_t)objs;
	atomic.count_props_ptr = (uintptr_t)count_props;
	atomic.props_ptr = (uintptr_t)props;
	atomic.prop_values_ptr = (uintptr_t)vals;

	int rc = xioctl(fd, DRM_IOCTL_MODE_ATOMIC, &atomic);
	if (rc < 0) {
		perror("DRM_IOCTL_MODE_ATOMIC");
	} else {
		printf("OK: CRTC %u", info.crtc_id);
		if (mode_name)
			printf(" DOVI_OUTPUT_MODE=%s (%" PRIu64 ") rpu_blob=%u",
			       mode_name, mode_val, blob_id);
		if (hdr10plus_arg)
			printf(" HDR10PLUS_METADATA=%s (blob=%u)",
			       hdr10plus_arg, hdr10plus_blob_id);
		printf("%s%s\n",
		       test_only ? " [TEST_ONLY]" : "",
		       (want_event && !test_only) ? " [EVENT]" : "");
		if (want_event && !test_only && wait_for_flip_event(fd) < 0)
			rc = -1;
	}

	if (blob_id) {
		struct drm_mode_destroy_blob db = { .blob_id = blob_id };
		xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
	}
	if (hdr10plus_blob_id) {
		struct drm_mode_destroy_blob db = { .blob_id = hdr10plus_blob_id };
		xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
	}

	close(fd);
	return rc < 0 ? 1 : 0;
}
