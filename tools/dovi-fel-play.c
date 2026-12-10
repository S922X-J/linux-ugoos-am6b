// SPDX-License-Identifier: GPL-2.0-only
/*
 * Zero-dependency userspace Dolby Vision + Profile 7 FEL atomic DRM
 * reference/test player for drm/meson on Ugoos AM6B+ (Amlogic S922X-J / G12B).
 *
 * Demonstrates how userspace players (Kodi / mpv / FFmpeg) drive drm/meson:
 *   1. Discovers the CRTC exposing DOVI_OUTPUT_MODE and DOVI_RPU_METADATA,
 *      dynamically resolving property IDs and enum values (no hardcoded IDs),
 *      plus OSD1 (primary), VD1 (meson_overlay_plane), and VD2
 *      (meson_vd2_el_plane) planes.
 *   2. Extracts per-frame HEVC UNSPEC62 ((nal_hdr >> 1) & 0x3f == 62) Dolby
 *      Vision RPU NAL units from Annex-B .hevc/.h265 elementary streams or
 *      raw RPU files, rejecting any RPU > 4096 bytes instead of truncating.
 *   3. Allocates linear dumb NV12 framebuffers for VD1 (Base Layer) and
 *      optionally VD2 (Profile 7 FEL Enhancement Layer, full or half res),
 *      plus an optional transparent ARGB8888 OSD1 overlay to exercise Core 2A.
 *   4. Submits VSYNC-paced DRM_IOCTL_MODE_ATOMIC commits with
 *      DRM_MODE_PAGE_FLIP_EVENT, polls for DRM_EVENT_FLIP_COMPLETE, and
 *      cleanly restores DOVI_OUTPUT_MODE=off and disables VD2/VD1 on exit
 *      or SIGINT/SIGTERM.
 *
 * Build (zero external libraries; pure C11 + Linux kernel UAPI headers):
 *   gcc -std=c11 -O2 -Wall -Wextra -Werror tools/dovi-fel-play.c -o dovi-fel-play
 */

#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#include <drm/drm.h>
#include <drm/drm_fourcc.h>
#include <drm/drm_mode.h>

#define MAX_MODE_ENUMS 16
#define MAX_RPU_BYTES  4096
#define MAX_ATOMIC_OBJS  8
#define MAX_ATOMIC_PROPS 96

static volatile sig_atomic_t g_stop = 0;

static void handle_signal(int sig)
{
	(void)sig;
	g_stop = 1;
}

static int xioctl(int fd, unsigned long req, void *arg)
{
	int rc;

	do {
		rc = ioctl(fd, req, arg);
	} while (rc == -1 && errno == EINTR && !g_stop);
	return rc;
}

static uint64_t monotonic_ms(void)
{
	struct timespec ts;

	if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
		return 0;
	return (uint64_t)ts.tv_sec * 1000u + (uint64_t)(ts.tv_nsec / 1000000L);
}

/* -------------------------------------------------------------------------
 * RPU extraction (Annex-B HEVC UNSPEC62 + raw RPU fallback)
 * ------------------------------------------------------------------------- */

struct rpu_frame {
	uint8_t *data;
	uint32_t len;
};

struct rpu_stream {
	struct rpu_frame *frames;
	size_t count;
	size_t cap;
};

static void rpu_stream_free(struct rpu_stream *s)
{
	if (!s)
		return;
	for (size_t i = 0; i < s->count; i++)
		free(s->frames[i].data);
	free(s->frames);
	s->frames = NULL;
	s->count = 0;
	s->cap = 0;
}

static int rpu_stream_push(struct rpu_stream *s, const uint8_t *data, size_t len)
{
	if (len == 0 || len > MAX_RPU_BYTES) {
		fprintf(stderr, "RPU frame %zu invalid size %zu (max %u)\n",
			s->count, len, MAX_RPU_BYTES);
		return -1;
	}
	if (s->count == s->cap) {
		size_t next_cap = s->cap ? s->cap * 2 : 64;
		if (next_cap < s->cap || next_cap > SIZE_MAX / sizeof(*s->frames))
			return -1;
		struct rpu_frame *tmp = realloc(s->frames, next_cap * sizeof(*tmp));
		if (!tmp) {
			perror("realloc(rpu_frames)");
			return -1;
		}
		s->frames = tmp;
		s->cap = next_cap;
	}
	uint8_t *copy = malloc(len);
	if (!copy) {
		perror("malloc(rpu_frame)");
		return -1;
	}
	memcpy(copy, data, len);
	s->frames[s->count].data = copy;
	s->frames[s->count].len = (uint32_t)len;
	s->count++;
	return 0;
}

enum nal_capture_kind {
	NAL_CAP_NONE = 0,
	NAL_CAP_UNSPEC62,
	NAL_CAP_RAW19,
};

struct annexb_parser {
	struct rpu_stream unspec62;
	struct rpu_stream raw19;
	bool saw_start_code;
	bool saw_hevc_nal;
	bool in_nal;
	bool skip_nal;
	enum nal_capture_kind cap_kind;
	uint8_t nal_buf[MAX_RPU_BYTES];
	size_t nal_len;
	size_t nal_total_seen;
	size_t unspec62_index;
	size_t raw19_index;
	uint8_t raw_file_buf[MAX_RPU_BYTES];
	size_t raw_file_len;
	bool raw_file_overflow;
	size_t zeros;
};

static int annexb_emit_byte(struct annexb_parser *p, uint8_t b)
{
	if (!p->in_nal || p->skip_nal)
		return 0;

	if (p->nal_len == 0) {
		uint8_t nal_type = (uint8_t)((b >> 1) & 0x3fu);
		if ((b & 0x80u) == 0 && nal_type == 62) {
			p->cap_kind = NAL_CAP_UNSPEC62;
			p->saw_hevc_nal = true;
		} else if (b == 0x19u && !p->saw_hevc_nal) {
			p->cap_kind = NAL_CAP_RAW19;
		} else {
			if ((b & 0x80u) == 0 &&
			    (nal_type <= 21 || (nal_type >= 32 && nal_type <= 40)))
				p->saw_hevc_nal = true;
			p->skip_nal = true;
			return 0;
		}
	}

	if (p->cap_kind == NAL_CAP_UNSPEC62 && p->nal_len == 2 && b != 0x19u) {
		p->skip_nal = true;
		return 0;
	}

	if (p->nal_len >= MAX_RPU_BYTES) {
		if (p->cap_kind == NAL_CAP_UNSPEC62) {
			fprintf(stderr,
				"Error: HEVC UNSPEC62 RPU NAL #%zu exceeds maximum %u bytes\n",
				p->unspec62_index, MAX_RPU_BYTES);
			return -1;
		}
		if (p->cap_kind == NAL_CAP_RAW19) {
			fprintf(stderr,
				"Error: raw RPU #%zu exceeds maximum %u bytes\n",
				p->raw19_index, MAX_RPU_BYTES);
			return -1;
		}
		p->skip_nal = true;
		return 0;
	}

	p->nal_buf[p->nal_len++] = b;
	return 0;
}

static int annexb_flush_nal(struct annexb_parser *p)
{
	int rc = 0;

	if (!p->in_nal || p->skip_nal || p->nal_len == 0)
		goto reset;

	if (p->cap_kind == NAL_CAP_UNSPEC62) {
		/*
		 * HEVC UNSPEC62 NAL unit: 2-byte NAL header followed by
		 * Dolby Vision RPU prefix 0x19 and EBSP payload.
		 * Strip the 2-byte HEVC header so the blob starts at 0x19
		 * regardless of nuh_temporal_id_plus1.
		 */
		if (p->nal_len >= 6 && p->nal_buf[2] == 0x19u) {
			rc = rpu_stream_push(&p->unspec62,
					     p->nal_buf + 2, p->nal_len - 2);
			p->unspec62_index++;
		}
	} else if (p->cap_kind == NAL_CAP_RAW19 && !p->saw_hevc_nal) {
		if (p->nal_len >= 6 && p->nal_buf[0] == 0x19u) {
			rc = rpu_stream_push(&p->raw19, p->nal_buf, p->nal_len);
			p->raw19_index++;
		}
	}

reset:
	p->in_nal = false;
	p->skip_nal = false;
	p->cap_kind = NAL_CAP_NONE;
	p->nal_len = 0;
	return rc;
}

static int load_rpu_stream(const char *path, struct rpu_stream *out)
{
	FILE *fp = fopen(path, "rb");
	if (!fp) {
		perror(path);
		return -1;
	}

	struct annexb_parser *p = calloc(1, sizeof(*p));
	if (!p) {
		perror("calloc(annexb_parser)");
		fclose(fp);
		return -1;
	}

	uint8_t chunk[65536];
	size_t nread;
	int rc = 0;

	while ((nread = fread(chunk, 1, sizeof(chunk), fp)) > 0) {
		for (size_t i = 0; i < nread; i++) {
			uint8_t b = chunk[i];

			if (!p->saw_start_code) {
				if (p->raw_file_len < MAX_RPU_BYTES)
					p->raw_file_buf[p->raw_file_len++] = b;
				else
					p->raw_file_overflow = true;
			}

			if (b == 0x00u) {
				p->zeros++;
				continue;
			}

			if (b == 0x01u && p->zeros >= 2) {
				/* Annex-B 3-byte (00 00 01) or 4-byte (00 00 00 01) start code */
				if (p->in_nal) {
					rc = annexb_flush_nal(p);
					if (rc < 0)
						goto done;
				}
				p->saw_start_code = true;
				p->in_nal = true;
				p->skip_nal = false;
				p->cap_kind = NAL_CAP_NONE;
				p->nal_len = 0;
				p->nal_total_seen++;
				p->zeros = 0;
				continue;
			}

			if (p->in_nal) {
				while (p->zeros > 0) {
					rc = annexb_emit_byte(p, 0x00u);
					if (rc < 0)
						goto done;
					p->zeros--;
				}
				rc = annexb_emit_byte(p, b);
				if (rc < 0)
					goto done;
			} else {
				p->zeros = 0;
			}
		}
	}

	if (ferror(fp)) {
		fprintf(stderr, "Error reading %s\n", path);
		rc = -1;
		goto done;
	}

	if (p->in_nal) {
		rc = annexb_flush_nal(p);
		if (rc < 0)
			goto done;
	}

	if (p->saw_start_code) {
		if (p->unspec62.count > 0) {
			*out = p->unspec62;
			memset(&p->unspec62, 0, sizeof(p->unspec62));
		} else if (!p->saw_hevc_nal && p->raw19.count > 0) {
			*out = p->raw19;
			memset(&p->raw19, 0, sizeof(p->raw19));
		} else {
			fprintf(stderr,
				"No Dolby Vision HEVC UNSPEC62 RPU NAL units found in %s\n",
				path);
			rc = -1;
		}
	} else {
		/* No Annex-B start codes: treat as raw single RPU file */
		if (p->raw_file_overflow) {
			fprintf(stderr,
				"Error: raw RPU file %s exceeds maximum %u bytes\n",
				path, MAX_RPU_BYTES);
			rc = -1;
		} else if (p->raw_file_len >= 6 &&
			   p->raw_file_buf[0] == 0x7cu &&
			   p->raw_file_buf[1] == 0x01u &&
			   p->raw_file_buf[2] == 0x19u) {
			rc = rpu_stream_push(out, p->raw_file_buf + 2,
					     p->raw_file_len - 2);
		} else if (p->raw_file_len >= 6 && p->raw_file_buf[0] == 0x19u) {
			rc = rpu_stream_push(out, p->raw_file_buf, p->raw_file_len);
		} else {
			fprintf(stderr,
				"Error: %s is neither an Annex-B HEVC stream nor a valid raw Dolby Vision RPU\n",
				path);
			rc = -1;
		}
	}

done:
	rpu_stream_free(&p->unspec62);
	rpu_stream_free(&p->raw19);
	free(p);
	fclose(fp);
	return rc;
}

/* -------------------------------------------------------------------------
 * DRM / KMS discovery and atomic request builder
 * ------------------------------------------------------------------------- */

enum plane_kind {
	PLANE_KIND_UNKNOWN = 0,
	PLANE_KIND_OVERLAY,
	PLANE_KIND_PRIMARY,
	PLANE_KIND_CURSOR,
};

struct plane_info {
	bool found;
	uint32_t id;
	enum plane_kind kind;
	uint64_t type_val;
	uint64_t zpos;
	bool has_zpos;
	uint32_t format_count;
	bool has_nv12;
	bool has_argb8888;
	bool has_fbc_yuv;

	uint32_t prop_fb_id;
	uint32_t prop_crtc_id;
	uint32_t prop_src_x;
	uint32_t prop_src_y;
	uint32_t prop_src_w;
	uint32_t prop_src_h;
	uint32_t prop_crtc_x;
	uint32_t prop_crtc_y;
	uint32_t prop_crtc_w;
	uint32_t prop_crtc_h;

	/* Saved initial state for best-effort OSD1 restore on exit */
	uint64_t saved_fb_id;
	uint64_t saved_crtc_id;
	uint64_t saved_src_x;
	uint64_t saved_src_y;
	uint64_t saved_src_w;
	uint64_t saved_src_h;
	uint64_t saved_crtc_x;
	uint64_t saved_crtc_y;
	uint64_t saved_crtc_w;
	uint64_t saved_crtc_h;
};

struct drm_env {
	uint32_t crtc_id;
	uint32_t crtc_index;
	uint32_t prop_dovi_mode;
	uint32_t prop_dovi_rpu;
	uint32_t prop_active;
	uint32_t prop_mode_id;
	uint64_t cur_dovi_mode;
	uint64_t cur_dovi_rpu;
	struct drm_mode_property_enum mode_enums[MAX_MODE_ENUMS];
	uint32_t mode_enum_count;

	bool mode_valid;
	struct drm_mode_modeinfo active_mode;

	/* Connected connector fallback if CRTC has no active mode yet */
	bool conn_found;
	uint32_t conn_id;
	uint32_t conn_prop_crtc_id;
	bool conn_has_mode;
	struct drm_mode_modeinfo conn_pref_mode;

	struct plane_info osd1;
	struct plane_info vd1;
	struct plane_info vd2;
};

struct atomic_req {
	uint32_t objs[MAX_ATOMIC_OBJS];
	uint32_t count_props[MAX_ATOMIC_OBJS];
	uint32_t props[MAX_ATOMIC_PROPS];
	uint64_t vals[MAX_ATOMIC_PROPS];
	uint32_t num_objs;
	uint32_t num_props;
	bool error;
};

static void atomic_req_init(struct atomic_req *r)
{
	memset(r, 0, sizeof(*r));
}

static void atomic_req_begin_obj(struct atomic_req *r, uint32_t obj_id)
{
	if (r->error || obj_id == 0 || r->num_objs >= MAX_ATOMIC_OBJS) {
		r->error = true;
		return;
	}
	r->objs[r->num_objs] = obj_id;
	r->count_props[r->num_objs] = 0;
	r->num_objs++;
}

static void atomic_req_add(struct atomic_req *r, uint32_t prop_id, uint64_t val)
{
	if (r->error || r->num_objs == 0 || prop_id == 0 ||
	    r->num_props >= MAX_ATOMIC_PROPS) {
		r->error = true;
		return;
	}
	r->props[r->num_props] = prop_id;
	r->vals[r->num_props] = val;
	r->num_props++;
	r->count_props[r->num_objs - 1]++;
}

static void atomic_req_set_plane(struct atomic_req *r, const struct plane_info *p,
				 uint32_t crtc_id, uint32_t fb_id,
				 uint32_t src_w, uint32_t src_h,
				 uint32_t crtc_w, uint32_t crtc_h)
{
	atomic_req_begin_obj(r, p->id);
	atomic_req_add(r, p->prop_fb_id, fb_id);
	atomic_req_add(r, p->prop_crtc_id, crtc_id);
	atomic_req_add(r, p->prop_src_x, 0);
	atomic_req_add(r, p->prop_src_y, 0);
	atomic_req_add(r, p->prop_src_w, (uint64_t)src_w << 16);
	atomic_req_add(r, p->prop_src_h, (uint64_t)src_h << 16);
	atomic_req_add(r, p->prop_crtc_x, 0);
	atomic_req_add(r, p->prop_crtc_y, 0);
	atomic_req_add(r, p->prop_crtc_w, crtc_w);
	atomic_req_add(r, p->prop_crtc_h, crtc_h);
}

static void atomic_req_disable_plane(struct atomic_req *r, const struct plane_info *p)
{
	atomic_req_set_plane(r, p, 0, 0, 0, 0, 0, 0);
}

static int atomic_req_commit(int fd, const struct atomic_req *r, uint32_t flags)
{
	if (r->error || r->num_objs == 0 || r->num_props == 0) {
		fprintf(stderr, "Internal error: malformed atomic request\n");
		return -1;
	}

	struct drm_mode_atomic atomic;
	memset(&atomic, 0, sizeof(atomic));
	atomic.flags = flags;
	atomic.count_objs = r->num_objs;
	atomic.objs_ptr = (uintptr_t)r->objs;
	atomic.count_props_ptr = (uintptr_t)r->count_props;
	atomic.props_ptr = (uintptr_t)r->props;
	atomic.prop_values_ptr = (uintptr_t)r->vals;

	return xioctl(fd, DRM_IOCTL_MODE_ATOMIC, &atomic);
}

static int resolve_mode_enum(const struct drm_env *env, const char *name,
			     uint64_t *val)
{
	for (uint32_t i = 0; i < env->mode_enum_count; i++) {
		if (strcmp(env->mode_enums[i].name, name) == 0) {
			*val = env->mode_enums[i].value;
			return 0;
		}
	}
	return -1;
}

static int inspect_plane(int fd, uint32_t plane_id, uint32_t crtc_bit,
			 struct plane_info *out)
{
	struct drm_mode_get_plane gp;
	uint32_t formats[64];

	memset(out, 0, sizeof(*out));
	memset(&gp, 0, sizeof(gp));
	gp.plane_id = plane_id;
	if (xioctl(fd, DRM_IOCTL_MODE_GETPLANE, &gp) < 0)
		return -1;

	if (!(gp.possible_crtcs & crtc_bit))
		return 0;

	if (gp.count_format_types > 0) {
		uint32_t cnt = gp.count_format_types < 64 ? gp.count_format_types : 64;
		gp.format_type_ptr = (uintptr_t)formats;
		gp.count_format_types = cnt;
		if (xioctl(fd, DRM_IOCTL_MODE_GETPLANE, &gp) < 0)
			return -1;
		for (uint32_t i = 0; i < cnt; i++) {
			if (formats[i] == DRM_FORMAT_NV12)
				out->has_nv12 = true;
			else if (formats[i] == DRM_FORMAT_ARGB8888)
				out->has_argb8888 = true;
			else if (formats[i] == DRM_FORMAT_YUV420_10BIT ||
				 formats[i] == DRM_FORMAT_YUV420_8BIT ||
				 formats[i] == DRM_FORMAT_YUV444)
				out->has_fbc_yuv = true;
		}
		out->format_count = cnt;
	}

	struct drm_mode_obj_get_properties props;
	uint32_t prop_ids[64];
	uint64_t prop_vals[64];

	memset(&props, 0, sizeof(props));
	props.obj_id = plane_id;
	props.obj_type = DRM_MODE_OBJECT_PLANE;
	props.props_ptr = (uintptr_t)prop_ids;
	props.prop_values_ptr = (uintptr_t)prop_vals;
	props.count_props = 64;
	if (xioctl(fd, DRM_IOCTL_MODE_OBJ_GETPROPERTIES, &props) < 0)
		return -1;

	for (uint32_t i = 0; i < props.count_props && i < 64; i++) {
		struct drm_mode_get_property p;
		struct drm_mode_property_enum enums[MAX_MODE_ENUMS];
		memset(&p, 0, sizeof(p));
		p.prop_id = prop_ids[i];
		p.enum_blob_ptr = (uintptr_t)enums;
		p.count_enum_blobs = MAX_MODE_ENUMS;
		if (xioctl(fd, DRM_IOCTL_MODE_GETPROPERTY, &p) < 0)
			continue;

		if (strcmp(p.name, "type") == 0) {
			out->type_val = prop_vals[i];
			uint32_t ecnt = p.count_enum_blobs < MAX_MODE_ENUMS ?
					p.count_enum_blobs : MAX_MODE_ENUMS;
			for (uint32_t e = 0; e < ecnt; e++) {
				if (enums[e].value == prop_vals[i]) {
					if (strcmp(enums[e].name, "Primary") == 0)
						out->kind = PLANE_KIND_PRIMARY;
					else if (strcmp(enums[e].name, "Overlay") == 0)
						out->kind = PLANE_KIND_OVERLAY;
					else if (strcmp(enums[e].name, "Cursor") == 0)
						out->kind = PLANE_KIND_CURSOR;
					break;
				}
			}
		} else if (strcmp(p.name, "zpos") == 0) {
			out->zpos = prop_vals[i];
			out->has_zpos = true;
		} else if (strcmp(p.name, "FB_ID") == 0) {
			out->prop_fb_id = p.prop_id;
			out->saved_fb_id = prop_vals[i];
		} else if (strcmp(p.name, "CRTC_ID") == 0) {
			out->prop_crtc_id = p.prop_id;
			out->saved_crtc_id = prop_vals[i];
		} else if (strcmp(p.name, "SRC_X") == 0) {
			out->prop_src_x = p.prop_id;
			out->saved_src_x = prop_vals[i];
		} else if (strcmp(p.name, "SRC_Y") == 0) {
			out->prop_src_y = p.prop_id;
			out->saved_src_y = prop_vals[i];
		} else if (strcmp(p.name, "SRC_W") == 0) {
			out->prop_src_w = p.prop_id;
			out->saved_src_w = prop_vals[i];
		} else if (strcmp(p.name, "SRC_H") == 0) {
			out->prop_src_h = p.prop_id;
			out->saved_src_h = prop_vals[i];
		} else if (strcmp(p.name, "CRTC_X") == 0) {
			out->prop_crtc_x = p.prop_id;
			out->saved_crtc_x = prop_vals[i];
		} else if (strcmp(p.name, "CRTC_Y") == 0) {
			out->prop_crtc_y = p.prop_id;
			out->saved_crtc_y = prop_vals[i];
		} else if (strcmp(p.name, "CRTC_W") == 0) {
			out->prop_crtc_w = p.prop_id;
			out->saved_crtc_w = prop_vals[i];
		} else if (strcmp(p.name, "CRTC_H") == 0) {
			out->prop_crtc_h = p.prop_id;
			out->saved_crtc_h = prop_vals[i];
		}
	}

	out->found = true;
	out->id = plane_id;
	return 1;
}

static void find_connected_connector(int fd, struct drm_env *env,
				     const uint32_t *conns, uint32_t count_conns)
{
	for (uint32_t i = 0; i < count_conns; i++) {
		struct drm_mode_get_connector c;
		struct drm_mode_modeinfo modes[64];
		uint32_t encoders[8];
		uint32_t prop_ids[32];
		uint64_t prop_vals[32];

		memset(&c, 0, sizeof(c));
		c.connector_id = conns[i];
		if (xioctl(fd, DRM_IOCTL_MODE_GETCONNECTOR, &c) < 0)
			continue;
		if (c.connection != 1 /* DRM_MODE_CONNECTED */)
			continue;

		uint32_t mcnt = c.count_modes < 64 ? c.count_modes : 64;
		uint32_t ecnt = c.count_encoders < 8 ? c.count_encoders : 8;
		uint32_t pcnt = c.count_props < 32 ? c.count_props : 32;
		c.modes_ptr = (uintptr_t)modes;
		c.count_modes = mcnt;
		c.encoders_ptr = (uintptr_t)encoders;
		c.count_encoders = ecnt;
		c.props_ptr = (uintptr_t)prop_ids;
		c.prop_values_ptr = (uintptr_t)prop_vals;
		c.count_props = pcnt;
		if (xioctl(fd, DRM_IOCTL_MODE_GETCONNECTOR, &c) < 0)
			continue;

		uint32_t crtc_id_prop = 0;
		for (uint32_t p = 0; p < c.count_props && p < 32; p++) {
			struct drm_mode_get_property gp;
			memset(&gp, 0, sizeof(gp));
			gp.prop_id = prop_ids[p];
			if (xioctl(fd, DRM_IOCTL_MODE_GETPROPERTY, &gp) == 0 &&
			    strcmp(gp.name, "CRTC_ID") == 0) {
				crtc_id_prop = gp.prop_id;
				break;
			}
		}

		if (!crtc_id_prop)
			continue;

		/* Prefer HDMI-A connector if multiple are connected */
		bool is_hdmi = (c.connector_type == DRM_MODE_CONNECTOR_HDMIA ||
				c.connector_type == DRM_MODE_CONNECTOR_HDMIB);
		if (env->conn_found && !is_hdmi)
			continue;

		env->conn_found = true;
		env->conn_id = c.connector_id;
		env->conn_prop_crtc_id = crtc_id_prop;
		env->conn_has_mode = false;
		if (c.count_modes > 0) {
			env->conn_pref_mode = modes[0];
			for (uint32_t m = 0; m < c.count_modes && m < 64; m++) {
				if (modes[m].type & DRM_MODE_TYPE_PREFERRED) {
					env->conn_pref_mode = modes[m];
					break;
				}
			}
			env->conn_has_mode = true;
		}
		if (is_hdmi)
			break;
	}
}

static int discover_drm(int fd, struct drm_env *env)
{
	struct drm_mode_card_res res;
	uint32_t crtcs[16];
	uint32_t conns[16];

	memset(env, 0, sizeof(*env));
	memset(&res, 0, sizeof(res));
	res.crtc_id_ptr = (uintptr_t)crtcs;
	res.count_crtcs = 16;
	res.connector_id_ptr = (uintptr_t)conns;
	res.count_connectors = 16;
	if (xioctl(fd, DRM_IOCTL_MODE_GETRESOURCES, &res) < 0) {
		perror("DRM_IOCTL_MODE_GETRESOURCES");
		return -1;
	}

	bool found_crtc = false;
	for (uint32_t i = 0; i < res.count_crtcs && i < 16; i++) {
		struct drm_mode_obj_get_properties props;
		uint32_t prop_ids[64];
		uint64_t prop_vals[64];
		uint32_t mode_prop = 0, rpu_prop = 0;
		uint32_t active_prop = 0, mode_id_prop = 0;
		uint64_t cur_mode = 0, cur_rpu = 0;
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
				cur_mode = prop_vals[p];
				saved_enum_count = gp.count_enum_blobs < MAX_MODE_ENUMS ?
						   gp.count_enum_blobs : MAX_MODE_ENUMS;
				memcpy(saved_enums, enums,
				       saved_enum_count * sizeof(enums[0]));
			} else if (strcmp(gp.name, "DOVI_RPU_METADATA") == 0) {
				rpu_prop = gp.prop_id;
				cur_rpu = prop_vals[p];
			} else if (strcmp(gp.name, "ACTIVE") == 0) {
				active_prop = gp.prop_id;
			} else if (strcmp(gp.name, "MODE_ID") == 0) {
				mode_id_prop = gp.prop_id;
			}
		}

		if (mode_prop && rpu_prop) {
			env->crtc_id = crtcs[i];
			env->crtc_index = i;
			env->prop_dovi_mode = mode_prop;
			env->prop_dovi_rpu = rpu_prop;
			env->prop_active = active_prop;
			env->prop_mode_id = mode_id_prop;
			env->cur_dovi_mode = cur_mode;
			env->cur_dovi_rpu = cur_rpu;
			env->mode_enum_count = saved_enum_count;
			memcpy(env->mode_enums, saved_enums,
			       saved_enum_count * sizeof(saved_enums[0]));
			found_crtc = true;
			break;
		}
	}

	if (!found_crtc) {
		fprintf(stderr, "No CRTC exposing DOVI_OUTPUT_MODE + DOVI_RPU_METADATA found.\n");
		return -1;
	}

	struct drm_mode_crtc crtc_info;
	memset(&crtc_info, 0, sizeof(crtc_info));
	crtc_info.crtc_id = env->crtc_id;
	if (xioctl(fd, DRM_IOCTL_MODE_GETCRTC, &crtc_info) == 0 &&
	    crtc_info.mode_valid && crtc_info.mode.hdisplay > 0 &&
	    crtc_info.mode.vdisplay > 0) {
		env->mode_valid = true;
		env->active_mode = crtc_info.mode;
	}

	find_connected_connector(fd, env, conns,
				 res.count_connectors < 16 ? res.count_connectors : 16);

	/* Discover planes compatible with this CRTC */
	struct drm_mode_get_plane_res pres;
	uint32_t plane_ids[32];

	memset(&pres, 0, sizeof(pres));
	pres.plane_id_ptr = (uintptr_t)plane_ids;
	pres.count_planes = 32;
	if (xioctl(fd, DRM_IOCTL_MODE_GETPLANERESOURCES, &pres) < 0) {
		perror("DRM_IOCTL_MODE_GETPLANERESOURCES");
		return -1;
	}

	uint32_t crtc_bit = 1u << env->crtc_index;
	struct plane_info overlays[16];
	uint32_t overlay_count = 0;

	for (uint32_t i = 0; i < pres.count_planes && i < 32; i++) {
		struct plane_info pi;
		int rc = inspect_plane(fd, plane_ids[i], crtc_bit, &pi);
		if (rc <= 0)
			continue;

		if (pi.kind == PLANE_KIND_PRIMARY && !env->osd1.found) {
			env->osd1 = pi;
		} else if (pi.kind == PLANE_KIND_OVERLAY && pi.has_nv12 &&
			   overlay_count < 16) {
			overlays[overlay_count++] = pi;
		}
	}

	/*
	 * Identify VD1 (meson_overlay_plane) vs VD2 (meson_vd2_el_plane):
	 *   - VD1 exposes Amlogic FBC / extended YUV formats (YUV420_10BIT,
	 *     YUV420_8BIT, YUV444) and is registered before VD2.
	 *   - VD2 exposes only linear YUV formats (NV12/NV21/YUV420/YUV422/YUYV).
	 * Fall back to registration order if format sets tie.
	 */
	for (uint32_t i = 0; i < overlay_count; i++) {
		if (!env->vd1.found && overlays[i].has_fbc_yuv)
			env->vd1 = overlays[i];
	}
	for (uint32_t i = 0; i < overlay_count; i++) {
		if (env->vd1.found && overlays[i].id == env->vd1.id)
			continue;
		if (!env->vd1.found)
			env->vd1 = overlays[i];
		else if (!env->vd2.found)
			env->vd2 = overlays[i];
	}

	return 0;
}

static void print_drm_env(const struct drm_env *env)
{
	printf("CRTC %u (index %u): ", env->crtc_id, env->crtc_index);
	if (env->mode_valid) {
		printf("active mode %ux%u@%uHz\n",
		       env->active_mode.hdisplay, env->active_mode.vdisplay,
		       env->active_mode.vrefresh);
	} else if (env->conn_found && env->conn_has_mode) {
		printf("inactive (connector %u preferred %ux%u@%uHz)\n",
		       env->conn_id,
		       env->conn_pref_mode.hdisplay,
		       env->conn_pref_mode.vdisplay,
		       env->conn_pref_mode.vrefresh);
	} else {
		printf("inactive (no mode discovered)\n");
	}

	printf("  DOVI_OUTPUT_MODE (id=%u, cur=%" PRIu64 "):",
	       env->prop_dovi_mode, env->cur_dovi_mode);
	for (uint32_t i = 0; i < env->mode_enum_count; i++) {
		printf(" %s=%" PRIu64, env->mode_enums[i].name,
		       (uint64_t)env->mode_enums[i].value);
	}
	printf("\n");
	printf("  DOVI_RPU_METADATA (id=%u, blob=%" PRIu64 ")\n",
	       env->prop_dovi_rpu, env->cur_dovi_rpu);

	if (env->osd1.found) {
		printf("  OSD1 primary plane: id=%u formats=%u ARGB8888=%s zpos=%" PRIu64 " cur_fb=%" PRIu64 "\n",
		       env->osd1.id, env->osd1.format_count,
		       env->osd1.has_argb8888 ? "yes" : "no",
		       env->osd1.has_zpos ? env->osd1.zpos : 0,
		       env->osd1.saved_fb_id);
	} else {
		printf("  OSD1 primary plane: not found\n");
	}

	if (env->vd1.found) {
		printf("  VD1  overlay plane: id=%u formats=%u NV12=%s FBC_YUV=%s zpos=%" PRIu64 "\n",
		       env->vd1.id, env->vd1.format_count,
		       env->vd1.has_nv12 ? "yes" : "no",
		       env->vd1.has_fbc_yuv ? "yes" : "no",
		       env->vd1.has_zpos ? env->vd1.zpos : 0);
	} else {
		printf("  VD1  overlay plane: not found\n");
	}

	if (env->vd2.found) {
		printf("  VD2  EL plane:      id=%u formats=%u NV12=%s linear-only=%s zpos=%" PRIu64 "\n",
		       env->vd2.id, env->vd2.format_count,
		       env->vd2.has_nv12 ? "yes" : "no",
		       env->vd2.has_fbc_yuv ? "no" : "yes",
		       env->vd2.has_zpos ? env->vd2.zpos : 0);
	} else {
		printf("  VD2  EL plane:      not found (single-layer only)\n");
	}
}

/* -------------------------------------------------------------------------
 * Dumb framebuffer helpers (NV12 for VD1/VD2, ARGB8888 for OSD1)
 * ------------------------------------------------------------------------- */

struct dumb_fb {
	uint32_t fb_id;
	uint32_t handle;
	uint32_t width;
	uint32_t height;
	uint32_t pitch;
	uint64_t size;
	uint32_t fourcc;
	uint8_t *map;
};

static void destroy_dumb_fb(int fd, struct dumb_fb *fb)
{
	if (!fb)
		return;
	if (fb->map && fb->map != MAP_FAILED)
		munmap(fb->map, (size_t)fb->size);
	if (fb->fb_id) {
		uint32_t id = fb->fb_id;
		xioctl(fd, DRM_IOCTL_MODE_RMFB, &id);
	}
	if (fb->handle) {
		struct drm_mode_destroy_dumb dd;
		memset(&dd, 0, sizeof(dd));
		dd.handle = fb->handle;
		xioctl(fd, DRM_IOCTL_MODE_DESTROY_DUMB, &dd);
	}
	memset(fb, 0, sizeof(*fb));
}

static int create_dumb_nv12(int fd, uint32_t w, uint32_t h, struct dumb_fb *out)
{
	memset(out, 0, sizeof(*out));
	if (w < 2 || h < 2 || (w & 1u) || (h & 1u)) {
		fprintf(stderr, "NV12 dimensions must be even and >= 2x2 (got %ux%u)\n",
			w, h);
		return -1;
	}

	struct drm_mode_create_dumb cd;
	memset(&cd, 0, sizeof(cd));
	cd.width = w;
	cd.height = h + h / 2;
	cd.bpp = 8;
	if (xioctl(fd, DRM_IOCTL_MODE_CREATE_DUMB, &cd) < 0) {
		perror("DRM_IOCTL_MODE_CREATE_DUMB(NV12)");
		return -1;
	}

	out->handle = cd.handle;
	out->width = w;
	out->height = h;
	out->pitch = cd.pitch;
	out->size = cd.size;
	out->fourcc = DRM_FORMAT_NV12;

	struct drm_mode_fb_cmd2 fb2;
	memset(&fb2, 0, sizeof(fb2));
	fb2.width = w;
	fb2.height = h;
	fb2.pixel_format = DRM_FORMAT_NV12;
	fb2.flags = DRM_MODE_FB_MODIFIERS;
	fb2.handles[0] = cd.handle;
	fb2.handles[1] = cd.handle;
	fb2.pitches[0] = cd.pitch;
	fb2.pitches[1] = cd.pitch;
	fb2.offsets[0] = 0;
	fb2.offsets[1] = cd.pitch * h;
	fb2.modifier[0] = DRM_FORMAT_MOD_LINEAR;
	fb2.modifier[1] = DRM_FORMAT_MOD_LINEAR;

	if (xioctl(fd, DRM_IOCTL_MODE_ADDFB2, &fb2) < 0) {
		/* Fallback without explicit modifiers flag if driver rejects it */
		fb2.flags = 0;
		fb2.modifier[0] = 0;
		fb2.modifier[1] = 0;
		if (xioctl(fd, DRM_IOCTL_MODE_ADDFB2, &fb2) < 0) {
			perror("DRM_IOCTL_MODE_ADDFB2(NV12)");
			destroy_dumb_fb(fd, out);
			return -1;
		}
	}
	out->fb_id = fb2.fb_id;

	struct drm_mode_map_dumb md;
	memset(&md, 0, sizeof(md));
	md.handle = cd.handle;
	if (xioctl(fd, DRM_IOCTL_MODE_MAP_DUMB, &md) < 0) {
		perror("DRM_IOCTL_MODE_MAP_DUMB(NV12)");
		destroy_dumb_fb(fd, out);
		return -1;
	}

	out->map = mmap(NULL, (size_t)cd.size, PROT_READ | PROT_WRITE, MAP_SHARED,
			fd, (off_t)md.offset);
	if (out->map == MAP_FAILED) {
		perror("mmap(NV12)");
		out->map = NULL;
		destroy_dumb_fb(fd, out);
		return -1;
	}

	return 0;
}

static int create_dumb_argb8888(int fd, uint32_t w, uint32_t h, struct dumb_fb *out)
{
	memset(out, 0, sizeof(*out));
	struct drm_mode_create_dumb cd;
	memset(&cd, 0, sizeof(cd));
	cd.width = w;
	cd.height = h;
	cd.bpp = 32;
	if (xioctl(fd, DRM_IOCTL_MODE_CREATE_DUMB, &cd) < 0) {
		perror("DRM_IOCTL_MODE_CREATE_DUMB(ARGB8888)");
		return -1;
	}

	out->handle = cd.handle;
	out->width = w;
	out->height = h;
	out->pitch = cd.pitch;
	out->size = cd.size;
	out->fourcc = DRM_FORMAT_ARGB8888;

	struct drm_mode_fb_cmd2 fb2;
	memset(&fb2, 0, sizeof(fb2));
	fb2.width = w;
	fb2.height = h;
	fb2.pixel_format = DRM_FORMAT_ARGB8888;
	fb2.flags = DRM_MODE_FB_MODIFIERS;
	fb2.handles[0] = cd.handle;
	fb2.pitches[0] = cd.pitch;
	fb2.offsets[0] = 0;
	fb2.modifier[0] = DRM_FORMAT_MOD_LINEAR;

	if (xioctl(fd, DRM_IOCTL_MODE_ADDFB2, &fb2) < 0) {
		fb2.flags = 0;
		fb2.modifier[0] = 0;
		if (xioctl(fd, DRM_IOCTL_MODE_ADDFB2, &fb2) < 0) {
			perror("DRM_IOCTL_MODE_ADDFB2(ARGB8888)");
			destroy_dumb_fb(fd, out);
			return -1;
		}
	}
	out->fb_id = fb2.fb_id;

	struct drm_mode_map_dumb md;
	memset(&md, 0, sizeof(md));
	md.handle = cd.handle;
	if (xioctl(fd, DRM_IOCTL_MODE_MAP_DUMB, &md) < 0) {
		perror("DRM_IOCTL_MODE_MAP_DUMB(ARGB8888)");
		destroy_dumb_fb(fd, out);
		return -1;
	}

	out->map = mmap(NULL, (size_t)cd.size, PROT_READ | PROT_WRITE, MAP_SHARED,
			fd, (off_t)md.offset);
	if (out->map == MAP_FAILED) {
		perror("mmap(ARGB8888)");
		out->map = NULL;
		destroy_dumb_fb(fd, out);
		return -1;
	}

	return 0;
}

/* -------------------------------------------------------------------------
 * Synthetic test patterns & raw NV12 loader
 * ------------------------------------------------------------------------- */

/*
 * SMPTE-style PQ color bars in BT.2020 limited-range 8-bit YCbCr (~203 nits
 * PQ diffuse white = 0.58 signal level) over the top 75%, plus an 8-step PQ
 * grayscale luminance wedge (Y=16..235) along the bottom 25%.
 */
static void fill_nv12_smpte_pq(struct dumb_fb *fb)
{
	static const uint8_t bars[7][3] = {
		{ 143, 128, 128 }, /* White   */
		{ 135,  63, 133 }, /* Yellow  */
		{ 110, 146,  63 }, /* Cyan    */
		{ 102,  81,  68 }, /* Green   */
		{  57, 175, 188 }, /* Magenta */
		{  49, 110, 193 }, /* Red     */
		{  24, 193, 123 }, /* Blue    */
	};
	static const uint8_t steps[8] = {
		16, 47, 78, 109, 140, 171, 202, 235
	};

	uint8_t *y_plane = fb->map;
	uint8_t *uv_plane = fb->map + (size_t)fb->pitch * fb->height;
	uint32_t split_y = ((fb->height * 3u) / 4u) & ~1u;

	for (uint32_t y = 0; y < fb->height; y++) {
		uint8_t *y_row = y_plane + (size_t)y * fb->pitch;
		bool in_bars = (y < split_y);

		for (uint32_t x = 0; x < fb->width; x++) {
			if (in_bars) {
				uint32_t idx = (x * 7u) / fb->width;
				if (idx > 6)
					idx = 6;
				y_row[x] = bars[idx][0];
			} else {
				uint32_t idx = (x * 8u) / fb->width;
				if (idx > 7)
					idx = 7;
				y_row[x] = steps[idx];
			}
		}
	}

	for (uint32_t cy = 0; cy < fb->height / 2; cy++) {
		uint8_t *uv_row = uv_plane + (size_t)cy * fb->pitch;
		bool in_bars = (cy * 2u < split_y);

		for (uint32_t cx = 0; cx < fb->width / 2; cx++) {
			if (in_bars) {
				uint32_t idx = (cx * 7u) / (fb->width / 2u);
				if (idx > 6)
					idx = 6;
				uv_row[cx * 2u] = bars[idx][1];
				uv_row[cx * 2u + 1u] = bars[idx][2];
			} else {
				uv_row[cx * 2u] = 128;
				uv_row[cx * 2u + 1u] = 128;
			}
		}
	}
}

enum el_pattern_kind {
	EL_PAT_CHECKER = 0,
	EL_PAT_BARS,
	EL_PAT_NEUTRAL,
};

/*
 * Synthetic Profile 7 FEL residual test pattern centered on mid-level 128
 * so VD2 -> Core 1A composer routing (both 1:1 and 2x half-res) can be
 * verified both electrically and visually.
 */
static void fill_nv12_el_pattern(struct dumb_fb *fb, enum el_pattern_kind pat)
{
	uint8_t *y_plane = fb->map;
	uint8_t *uv_plane = fb->map + (size_t)fb->pitch * fb->height;

	if (pat == EL_PAT_NEUTRAL) {
		for (uint32_t y = 0; y < fb->height; y++)
			memset(y_plane + (size_t)y * fb->pitch, 128, fb->width);
		for (uint32_t cy = 0; cy < fb->height / 2; cy++)
			memset(uv_plane + (size_t)cy * fb->pitch, 128, fb->width);
		return;
	}

	uint32_t tile = fb->width >= 1920 ? 64u : 32u;

	for (uint32_t y = 0; y < fb->height; y++) {
		uint8_t *y_row = y_plane + (size_t)y * fb->pitch;
		for (uint32_t x = 0; x < fb->width; x++) {
			if (pat == EL_PAT_CHECKER) {
				bool hi = (((x / tile) ^ (y / tile)) & 1u) != 0;
				y_row[x] = hi ? 148u : 108u;
			} else {
				uint32_t band = (x * 4u) / fb->width;
				static const uint8_t dy[4] = { 104, 128, 152, 128 };
				y_row[x] = dy[band & 3u];
			}
		}
	}

	for (uint32_t cy = 0; cy < fb->height / 2; cy++) {
		uint8_t *uv_row = uv_plane + (size_t)cy * fb->pitch;
		for (uint32_t cx = 0; cx < fb->width / 2; cx++) {
			if (pat == EL_PAT_CHECKER) {
				bool hi = ((((cx * 2u) / tile) ^ ((cy * 2u) / tile)) & 1u) != 0;
				uv_row[cx * 2u] = hi ? 136u : 120u;
				uv_row[cx * 2u + 1u] = hi ? 120u : 136u;
			} else {
				uint32_t band = (cx * 4u) / (fb->width / 2u);
				static const uint8_t du[4] = { 128, 140, 128, 116 };
				static const uint8_t dv[4] = { 128, 116, 128, 140 };
				uv_row[cx * 2u] = du[band & 3u];
				uv_row[cx * 2u + 1u] = dv[band & 3u];
			}
		}
	}
}

static int load_nv12_file(struct dumb_fb *fb, const char *path)
{
	FILE *fp = fopen(path, "rb");
	if (!fp) {
		perror(path);
		return -1;
	}

	uint8_t *y_plane = fb->map;
	uint8_t *uv_plane = fb->map + (size_t)fb->pitch * fb->height;

	for (uint32_t y = 0; y < fb->height; y++) {
		if (fread(y_plane + (size_t)y * fb->pitch, 1, fb->width, fp) != fb->width) {
			fprintf(stderr, "Short read loading Y plane from %s (need %ux%u NV12)\n",
				path, fb->width, fb->height);
			fclose(fp);
			return -1;
		}
	}

	for (uint32_t cy = 0; cy < fb->height / 2; cy++) {
		if (fread(uv_plane + (size_t)cy * fb->pitch, 1, fb->width, fp) != fb->width) {
			fprintf(stderr, "Short read loading UV plane from %s (need %ux%u NV12)\n",
				path, fb->width, fb->height);
			fclose(fp);
			return -1;
		}
	}

	fclose(fp);
	return 0;
}

/*
 * Transparent ARGB8888 OSD1 buffer with a compact top-left status badge so
 * Core 2A graphics blending is active while leaving VD1+VD2 unobstructed.
 */
static void fill_argb_osd_badge(struct dumb_fb *fb, bool el_active)
{
	memset(fb->map, 0, (size_t)fb->size);

	uint32_t bx0 = fb->width / 40u;
	uint32_t by0 = fb->height / 36u;
	uint32_t bw = fb->width / 7u;
	uint32_t bh = fb->height / 20u;

	if (bw < 64)
		bw = 64;
	if (bh < 24)
		bh = 24;
	if (bx0 + bw >= fb->width)
		bw = fb->width - bx0 - 1;
	if (by0 + bh >= fb->height)
		bh = fb->height - by0 - 1;

	for (uint32_t y = by0; y < by0 + bh; y++) {
		uint32_t *row = (uint32_t *)(void *)(fb->map + (size_t)y * fb->pitch);
		for (uint32_t x = bx0; x < bx0 + bw; x++) {
			bool border = (x < bx0 + 2 || x >= bx0 + bw - 2 ||
				       y < by0 + 2 || y >= by0 + bh - 2);
			if (border) {
				row[x] = 0xE8FFFFFFu; /* Crisp white frame */
			} else {
				uint32_t rel_x = x - bx0;
				uint32_t seg = (rel_x * 3u) / bw;
				if (seg == 0)
					row[x] = 0xD020C060u; /* VD1 / Core 1A active */
				else if (seg == 1)
					row[x] = el_active ? 0xD020A0FFu : 0xB0303848u; /* VD2 EL */
				else
					row[x] = 0xD0F0A820u; /* OSD1 / Core 2A active */
			}
		}
	}
}

/* -------------------------------------------------------------------------
 * VBLANK flip event wait
 * ------------------------------------------------------------------------- */

static int wait_flip_event(int fd, uint32_t *seq_out,
			   uint32_t *sec_out, uint32_t *usec_out)
{
	struct pollfd pfd = { .fd = fd, .events = POLLIN };
	uint8_t evbuf[1024];

	while (!g_stop) {
		int prc = poll(&pfd, 1, 2000);
		if (prc < 0) {
			if (errno == EINTR)
				continue;
			perror("poll(DRM_EVENT_FLIP_COMPLETE)");
			return -1;
		}
		if (prc == 0) {
			fprintf(stderr, "Timed out waiting for DRM_EVENT_FLIP_COMPLETE\n");
			return -1;
		}

		ssize_t len = read(fd, evbuf, sizeof(evbuf));
		if (len < 0) {
			if (errno == EINTR)
				continue;
			perror("read(drm_event)");
			return -1;
		}
		if (len < (ssize_t)sizeof(struct drm_event)) {
			fprintf(stderr, "Short read on DRM event (%zd bytes)\n", len);
			return -1;
		}

		ssize_t off = 0;
		while (off + (ssize_t)sizeof(struct drm_event) <= len) {
			const struct drm_event *ev =
				(const struct drm_event *)(const void *)(evbuf + off);

			if (ev->length < sizeof(*ev) ||
			    off + (ssize_t)ev->length > len)
				break;
			if (ev->type == DRM_EVENT_FLIP_COMPLETE &&
			    ev->length >= sizeof(struct drm_event_vblank)) {
				const struct drm_event_vblank *vb =
					(const struct drm_event_vblank *)(const void *)ev;
				if (seq_out)
					*seq_out = vb->sequence;
				if (sec_out)
					*sec_out = vb->tv_sec;
				if (usec_out)
					*usec_out = vb->tv_usec;
				return 0;
			}
			off += (ssize_t)ev->length;
		}
	}

	return 1; /* Interrupted by SIGINT/SIGTERM */
}

static int create_blob(int fd, const void *data, uint32_t length, uint32_t *id_out)
{
	struct drm_mode_create_blob cb;

	memset(&cb, 0, sizeof(cb));
	cb.data = (uintptr_t)data;
	cb.length = length;
	if (xioctl(fd, DRM_IOCTL_MODE_CREATEPROPBLOB, &cb) < 0) {
		perror("DRM_IOCTL_MODE_CREATEPROPBLOB");
		return -1;
	}
	*id_out = cb.blob_id;
	return 0;
}

static void destroy_blob(int fd, uint32_t *blob_id)
{
	if (!blob_id || !*blob_id)
		return;
	struct drm_mode_destroy_blob db = { .blob_id = *blob_id };
	xioctl(fd, DRM_IOCTL_MODE_DESTROYPROPBLOB, &db);
	*blob_id = 0;
}

static bool parse_size_arg(const char *s, uint32_t *w, uint32_t *h)
{
	unsigned long lw = 0, lh = 0;
	char *end = NULL;

	errno = 0;
	lw = strtoul(s, &end, 10);
	if (errno || !end || (*end != 'x' && *end != 'X'))
		return false;
	lh = strtoul(end + 1, &end, 10);
	if (errno || !end || *end != '\0')
		return false;
	if (lw < 2 || lh < 2 || lw > 8192 || lh > 8192)
		return false;
	*w = (uint32_t)lw;
	*h = (uint32_t)lh;
	return true;
}

static bool parse_u32_arg(const char *s, uint32_t *out)
{
	char *end = NULL;
	errno = 0;
	unsigned long v = strtoul(s, &end, 10);
	if (errno || !end || *end != '\0' || v > UINT32_MAX)
		return false;
	*out = (uint32_t)v;
	return true;
}

enum el_mode {
	EL_NONE = 0,
	EL_HALF,
	EL_FULL,
	EL_CUSTOM,
};

static void usage(const char *prog)
{
	fprintf(stderr,
		"Usage: %s [options]\n"
		"  --device PATH        DRM device (default: /dev/dri/card0)\n"
		"  --list               List CRTC, DOVI properties/enums, and OSD1/VD1/VD2 planes\n"
		"  --parse-only         Parse --rpu/--hevc input without opening DRM\n"
		"  --mode MODE          DOVI_OUTPUT_MODE: off|tv-led|lldv-yuv422|lldv-rgb444|hdr10\n"
		"  --rpu PATH           Annex-B HEVC (.hevc/.h265) or raw RPU file\n"
		"  --hevc PATH          Alias for --rpu\n"
		"  --el MODE            VD2 Enhancement Layer: none|half|full (default: none)\n"
		"  --el-pattern PAT     Synthetic VD2 pattern: checker|bars|neutral (default: checker)\n"
		"  --osd MODE           OSD1 transparent badge (Core 2A): on|off (default: on)\n"
		"  --bl-size WxH        Override VD1 Base Layer size (default: CRTC size)\n"
		"  --el-size WxH        Override VD2 Enhancement Layer size (implies EL enabled)\n"
		"  --bl-nv12 PATH       Load raw NV12 frame into VD1 instead of synthetic PQ bars\n"
		"  --el-nv12 PATH       Load raw NV12 frame into VD2 instead of synthetic residual\n"
		"  --frames N           Submit N VSYNC-paced frames (0 = run for --seconds)\n"
		"  --seconds N          Duration in seconds before clean teardown (default: 5)\n"
		"  --test-only          Validate initial commit with DRM_MODE_ATOMIC_TEST_ONLY\n"
		"  --quiet              Suppress per-frame VBLANK logs\n",
		prog);
}

int main(int argc, char **argv)
{
	const char *dev_path = "/dev/dri/card0";
	const char *mode_name = NULL;
	const char *rpu_path = NULL;
	const char *bl_nv12_path = NULL;
	const char *el_nv12_path = NULL;
	enum el_mode el_mode = EL_NONE;
	enum el_pattern_kind el_pat = EL_PAT_CHECKER;
	bool use_osd = true;
	bool list_only = false;
	bool parse_only = false;
	bool test_only = false;
	bool quiet = false;
	uint32_t bl_w_override = 0, bl_h_override = 0;
	uint32_t el_w_override = 0, el_h_override = 0;
	uint32_t max_frames = 0;
	uint32_t seconds = 5;
	bool seconds_explicit = false;

	for (int i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--device") == 0 && i + 1 < argc) {
			dev_path = argv[++i];
		} else if (strcmp(argv[i], "--list") == 0) {
			list_only = true;
		} else if (strcmp(argv[i], "--parse-only") == 0) {
			parse_only = true;
		} else if (strcmp(argv[i], "--mode") == 0 && i + 1 < argc) {
			mode_name = argv[++i];
		} else if ((strcmp(argv[i], "--rpu") == 0 ||
			    strcmp(argv[i], "--hevc") == 0) && i + 1 < argc) {
			rpu_path = argv[++i];
		} else if (strcmp(argv[i], "--el") == 0 && i + 1 < argc) {
			const char *v = argv[++i];
			if (strcmp(v, "none") == 0)
				el_mode = EL_NONE;
			else if (strcmp(v, "half") == 0)
				el_mode = EL_HALF;
			else if (strcmp(v, "full") == 0)
				el_mode = EL_FULL;
			else {
				fprintf(stderr, "Unknown --el mode '%s'\n", v);
				return 2;
			}
		} else if (strcmp(argv[i], "--el-pattern") == 0 && i + 1 < argc) {
			const char *v = argv[++i];
			if (strcmp(v, "checker") == 0)
				el_pat = EL_PAT_CHECKER;
			else if (strcmp(v, "bars") == 0)
				el_pat = EL_PAT_BARS;
			else if (strcmp(v, "neutral") == 0)
				el_pat = EL_PAT_NEUTRAL;
			else {
				fprintf(stderr, "Unknown --el-pattern '%s'\n", v);
				return 2;
			}
		} else if (strcmp(argv[i], "--osd") == 0 && i + 1 < argc) {
			const char *v = argv[++i];
			if (strcmp(v, "on") == 0)
				use_osd = true;
			else if (strcmp(v, "off") == 0)
				use_osd = false;
			else {
				fprintf(stderr, "Unknown --osd value '%s'\n", v);
				return 2;
			}
		} else if (strcmp(argv[i], "--bl-size") == 0 && i + 1 < argc) {
			if (!parse_size_arg(argv[++i], &bl_w_override, &bl_h_override)) {
				fprintf(stderr, "Invalid --bl-size (expected WxH)\n");
				return 2;
			}
		} else if (strcmp(argv[i], "--el-size") == 0 && i + 1 < argc) {
			if (!parse_size_arg(argv[++i], &el_w_override, &el_h_override)) {
				fprintf(stderr, "Invalid --el-size (expected WxH)\n");
				return 2;
			}
			el_mode = EL_CUSTOM;
		} else if (strcmp(argv[i], "--bl-nv12") == 0 && i + 1 < argc) {
			bl_nv12_path = argv[++i];
		} else if (strcmp(argv[i], "--el-nv12") == 0 && i + 1 < argc) {
			el_nv12_path = argv[++i];
			if (el_mode == EL_NONE)
				el_mode = EL_HALF;
		} else if (strcmp(argv[i], "--frames") == 0 && i + 1 < argc) {
			if (!parse_u32_arg(argv[++i], &max_frames)) {
				fprintf(stderr, "Invalid --frames value\n");
				return 2;
			}
		} else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc) {
			if (!parse_u32_arg(argv[++i], &seconds)) {
				fprintf(stderr, "Invalid --seconds value\n");
				return 2;
			}
			seconds_explicit = true;
		} else if (strcmp(argv[i], "--test-only") == 0) {
			test_only = true;
		} else if (strcmp(argv[i], "--quiet") == 0) {
			quiet = true;
		} else if (strcmp(argv[i], "-h") == 0 || strcmp(argv[i], "--help") == 0) {
			usage(argv[0]);
			return 0;
		} else {
			usage(argv[0]);
			return 2;
		}
	}

	struct rpu_stream rpus = { 0 };
	if (rpu_path) {
		if (load_rpu_stream(rpu_path, &rpus) < 0) {
			rpu_stream_free(&rpus);
			return 1;
		}
		if (parse_only) {
			uint32_t min_len = UINT32_MAX, max_len = 0;
			for (size_t i = 0; i < rpus.count; i++) {
				if (rpus.frames[i].len < min_len)
					min_len = rpus.frames[i].len;
				if (rpus.frames[i].len > max_len)
					max_len = rpus.frames[i].len;
			}
			printf("Parsed %zu Dolby Vision RPU frame(s) from %s (min=%u max=%u bytes)\n",
			       rpus.count, rpu_path, min_len, max_len);
			rpu_stream_free(&rpus);
			return 0;
		}
	} else if (parse_only) {
		fprintf(stderr, "--parse-only requires --rpu or --hevc\n");
		return 2;
	}

	if (!list_only && !mode_name)
		mode_name = rpu_path ? "tv-led" : "off";

	int fd = open(dev_path, O_RDWR | O_CLOEXEC);
	if (fd < 0) {
		perror(dev_path);
		rpu_stream_free(&rpus);
		return 1;
	}

	struct drm_set_client_cap cap_uni = { DRM_CLIENT_CAP_UNIVERSAL_PLANES, 1 };
	xioctl(fd, DRM_IOCTL_SET_CLIENT_CAP, &cap_uni);

	struct drm_set_client_cap cap_atomic = { DRM_CLIENT_CAP_ATOMIC, 1 };
	if (xioctl(fd, DRM_IOCTL_SET_CLIENT_CAP, &cap_atomic) < 0) {
		perror("DRM_CLIENT_CAP_ATOMIC");
		close(fd);
		rpu_stream_free(&rpus);
		return 1;
	}

	struct drm_env env;
	if (discover_drm(fd, &env) < 0) {
		close(fd);
		rpu_stream_free(&rpus);
		return 1;
	}

	if (list_only) {
		print_drm_env(&env);
		close(fd);
		rpu_stream_free(&rpus);
		return 0;
	}

	uint64_t mode_val = 0, off_val = 0;
	if (resolve_mode_enum(&env, mode_name, &mode_val) < 0) {
		fprintf(stderr, "Unknown mode '%s' (available:", mode_name);
		for (uint32_t i = 0; i < env.mode_enum_count; i++)
			fprintf(stderr, " %s", env.mode_enums[i].name);
		fprintf(stderr, ")\n");
		close(fd);
		rpu_stream_free(&rpus);
		return 2;
	}
	if (resolve_mode_enum(&env, "off", &off_val) < 0) {
		fprintf(stderr, "CRTC DOVI_OUTPUT_MODE missing 'off' enum\n");
		close(fd);
		rpu_stream_free(&rpus);
		return 1;
	}

	if (!env.vd1.found) {
		fprintf(stderr, "VD1 overlay plane (NV12) not found on CRTC %u\n", env.crtc_id);
		close(fd);
		rpu_stream_free(&rpus);
		return 1;
	}
	if (el_mode != EL_NONE && !env.vd2.found) {
		fprintf(stderr,
			"VD2 enhancement-layer plane (meson_vd2_el_plane) not found on CRTC %u\n",
			env.crtc_id);
		close(fd);
		rpu_stream_free(&rpus);
		return 1;
	}

	/* Determine display geometry (activate preferred connector mode if CRTC inactive) */
	uint32_t disp_w = 0, disp_h = 0;
	uint32_t mode_blob_id = 0;
	bool need_initial_modeset_conn = false;

	if (env.mode_valid) {
		disp_w = env.active_mode.hdisplay;
		disp_h = env.active_mode.vdisplay;
	} else if (env.conn_found && env.conn_has_mode &&
		   env.prop_active && env.prop_mode_id) {
		disp_w = env.conn_pref_mode.hdisplay;
		disp_h = env.conn_pref_mode.vdisplay;
		if (create_blob(fd, &env.conn_pref_mode, sizeof(env.conn_pref_mode),
				&mode_blob_id) < 0) {
			close(fd);
			rpu_stream_free(&rpus);
			return 1;
		}
		need_initial_modeset_conn = true;
	} else {
		fprintf(stderr, "No active CRTC mode and no connected connector mode found\n");
		close(fd);
		rpu_stream_free(&rpus);
		return 1;
	}

	uint32_t bl_w = bl_w_override ? bl_w_override : (disp_w & ~1u);
	uint32_t bl_h = bl_h_override ? bl_h_override : (disp_h & ~1u);
	uint32_t el_w = 0, el_h = 0;
	uint32_t el_dst_w = disp_w, el_dst_h = disp_h;

	if (el_mode == EL_HALF) {
		el_w = (disp_w / 2u) & ~1u;
		el_h = (disp_h / 2u) & ~1u;
		/* Keep scale >= DRM_PLANE_NO_SCALING/2 (0.5x) for meson_vd2_atomic_check */
		el_dst_w = el_w * 2u;
		el_dst_h = el_h * 2u;
	} else if (el_mode == EL_FULL) {
		el_w = disp_w & ~1u;
		el_h = disp_h & ~1u;
		el_dst_w = el_w;
		el_dst_h = el_h;
	} else if (el_mode == EL_CUSTOM) {
		el_w = el_w_override & ~1u;
		el_h = el_h_override & ~1u;
		el_dst_w = (el_w * 2u < disp_w) ? (el_w * 2u) : disp_w;
		el_dst_h = (el_h * 2u < disp_h) ? (el_h * 2u) : disp_h;
	}

	struct dumb_fb vd1_fb = { 0 };
	struct dumb_fb vd2_fb = { 0 };
	struct dumb_fb osd_fb = { 0 };
	uint32_t cur_rpu_blob = 0;
	int exit_rc = 0;

	if (create_dumb_nv12(fd, bl_w, bl_h, &vd1_fb) < 0) {
		exit_rc = 1;
		goto cleanup_early;
	}
	if (bl_nv12_path) {
		if (load_nv12_file(&vd1_fb, bl_nv12_path) < 0) {
			exit_rc = 1;
			goto cleanup_early;
		}
	} else {
		fill_nv12_smpte_pq(&vd1_fb);
	}

	if (el_mode != EL_NONE) {
		if (create_dumb_nv12(fd, el_w, el_h, &vd2_fb) < 0) {
			exit_rc = 1;
			goto cleanup_early;
		}
		if (el_nv12_path) {
			if (load_nv12_file(&vd2_fb, el_nv12_path) < 0) {
				exit_rc = 1;
				goto cleanup_early;
			}
		} else {
			fill_nv12_el_pattern(&vd2_fb, el_pat);
		}
	}

	if (use_osd && env.osd1.found && env.osd1.has_argb8888) {
		/* Half-res OSD1 when >1080p saves CMA; OSD1 upscales up to 5x */
		uint32_t osd_w = disp_w > 1920 ? (disp_w / 2u) : disp_w;
		uint32_t osd_h = disp_h > 1080 ? (disp_h / 2u) : disp_h;
		if (create_dumb_argb8888(fd, osd_w, osd_h, &osd_fb) < 0) {
			exit_rc = 1;
			goto cleanup_early;
		}
		fill_argb_osd_badge(&osd_fb, el_mode != EL_NONE);
	} else {
		use_osd = false;
	}

	struct sigaction sa;
	memset(&sa, 0, sizeof(sa));
	sa.sa_handler = handle_signal;
	sigemptyset(&sa.sa_mask);
	sigaction(SIGINT, &sa, NULL);
	sigaction(SIGTERM, &sa, NULL);

	printf("dovi-fel-play: CRTC=%u (%ux%u) mode=%s (%" PRIu64 ") rpu_frames=%zu\n",
	       env.crtc_id, disp_w, disp_h, mode_name, mode_val, rpus.count);
	printf("  VD1=%u (%ux%u NV12)  VD2=%u (%s%ux%u)  OSD1=%u (%s)\n",
	       env.vd1.id, bl_w, bl_h,
	       env.vd2.found ? env.vd2.id : 0,
	       el_mode == EL_NONE ? "off " : (el_w * 2u <= bl_w ? "half-res " : "full-res "),
	       el_w, el_h,
	       env.osd1.found ? env.osd1.id : 0,
	       use_osd ? "ARGB8888 badge (Core 2A)" : "off");

	/* Frame 0: initial atomic commit with ALLOW_MODESET for DV bus-format switch */
	if (rpus.count > 0) {
		if (create_blob(fd, rpus.frames[0].data, rpus.frames[0].len,
				&cur_rpu_blob) < 0) {
			exit_rc = 1;
			goto cleanup_early;
		}
	}

	struct atomic_req req;
	atomic_req_init(&req);

	if (need_initial_modeset_conn) {
		atomic_req_begin_obj(&req, env.conn_id);
		atomic_req_add(&req, env.conn_prop_crtc_id, env.crtc_id);
	}

	atomic_req_begin_obj(&req, env.crtc_id);
	if (need_initial_modeset_conn) {
		atomic_req_add(&req, env.prop_active, 1);
		atomic_req_add(&req, env.prop_mode_id, mode_blob_id);
	}
	atomic_req_add(&req, env.prop_dovi_mode, mode_val);
	atomic_req_add(&req, env.prop_dovi_rpu, cur_rpu_blob);

	atomic_req_set_plane(&req, &env.vd1, env.crtc_id, vd1_fb.fb_id,
			     bl_w, bl_h, disp_w, disp_h);

	if (el_mode != EL_NONE) {
		atomic_req_set_plane(&req, &env.vd2, env.crtc_id, vd2_fb.fb_id,
				     el_w, el_h, el_dst_w, el_dst_h);
	} else if (env.vd2.found) {
		atomic_req_disable_plane(&req, &env.vd2);
	}

	if (env.osd1.found) {
		if (use_osd)
			atomic_req_set_plane(&req, &env.osd1, env.crtc_id, osd_fb.fb_id,
					     osd_fb.width, osd_fb.height, disp_w, disp_h);
		else
			atomic_req_disable_plane(&req, &env.osd1);
	}

	uint32_t init_flags = DRM_MODE_ATOMIC_ALLOW_MODESET |
			      (test_only ? DRM_MODE_ATOMIC_TEST_ONLY
					 : DRM_MODE_PAGE_FLIP_EVENT);

	if (atomic_req_commit(fd, &req, init_flags) < 0) {
		perror("DRM_IOCTL_MODE_ATOMIC(initial)");
		exit_rc = 1;
		goto cleanup_early;
	}

	if (test_only) {
		printf("OK: initial atomic TEST_ONLY succeeded.\n");
		goto cleanup_early;
	}

	uint32_t seq = 0, tv_sec = 0, tv_usec = 0;
	int wrc = wait_flip_event(fd, &seq, &tv_sec, &tv_usec);
	if (wrc < 0) {
		exit_rc = 1;
		goto teardown_drm;
	}
	if (wrc == 0 && !quiet) {
		printf("frame 0: flip complete seq=%u ts=%u.%06u rpu_blob=%u (%u B)\n",
		       seq, tv_sec, tv_usec, cur_rpu_blob,
		       rpus.count > 0 ? rpus.frames[0].len : 0u);
	}

	/* Steady-state VSYNC-paced loop */
	uint64_t start_ms = monotonic_ms();
	uint64_t deadline_ms = (max_frames == 0 || seconds_explicit) ?
			       (start_ms + (uint64_t)seconds * 1000u) : 0;
	uint32_t frame = 1;

	while (!g_stop) {
		if (max_frames > 0 && frame >= max_frames)
			break;
		if (deadline_ms > 0 && monotonic_ms() >= deadline_ms)
			break;

		uint32_t next_rpu_blob = cur_rpu_blob;
		uint32_t prev_rpu_blob = 0;
		size_t rpu_idx = 0;

		if (rpus.count > 1) {
			rpu_idx = frame % rpus.count;
			if (create_blob(fd, rpus.frames[rpu_idx].data,
					rpus.frames[rpu_idx].len, &next_rpu_blob) < 0) {
				exit_rc = 1;
				break;
			}
			prev_rpu_blob = cur_rpu_blob;
		}

		atomic_req_init(&req);
		atomic_req_begin_obj(&req, env.crtc_id);
		atomic_req_add(&req, env.prop_dovi_rpu, next_rpu_blob);
		atomic_req_set_plane(&req, &env.vd1, env.crtc_id, vd1_fb.fb_id,
				     bl_w, bl_h, disp_w, disp_h);
		if (el_mode != EL_NONE) {
			atomic_req_set_plane(&req, &env.vd2, env.crtc_id, vd2_fb.fb_id,
					     el_w, el_h, el_dst_w, el_dst_h);
		}

		if (atomic_req_commit(fd, &req,
				      DRM_MODE_ATOMIC_NONBLOCK |
				      DRM_MODE_PAGE_FLIP_EVENT) < 0) {
			if (prev_rpu_blob)
				destroy_blob(fd, &next_rpu_blob);
			if (g_stop)
				break;
			perror("DRM_IOCTL_MODE_ATOMIC(frame)");
			exit_rc = 1;
			break;
		}

		cur_rpu_blob = next_rpu_blob;

		wrc = wait_flip_event(fd, &seq, &tv_sec, &tv_usec);
		if (prev_rpu_blob)
			destroy_blob(fd, &prev_rpu_blob);
		if (wrc < 0) {
			exit_rc = 1;
			break;
		}
		if (wrc > 0)
			break;

		if (!quiet && (frame < 5 || (frame % 30) == 0)) {
			printf("frame %u: flip complete seq=%u ts=%u.%06u rpu[%zu]=%u B\n",
			       frame, seq, tv_sec, tv_usec, rpu_idx,
			       rpus.count > 0 ? rpus.frames[rpu_idx].len : 0u);
		}
		frame++;
	}

	printf("Submitted %u VSYNC-paced frame(s)%s; restoring DOVI_OUTPUT_MODE=off...\n",
	       frame, g_stop ? " (signal received)" : "");

teardown_drm:
	/* Clear stop flag briefly so xioctl retries EINTR during cleanup commit */
	g_stop = 0;

	atomic_req_init(&req);
	atomic_req_begin_obj(&req, env.crtc_id);
	atomic_req_add(&req, env.prop_dovi_mode, off_val);
	atomic_req_add(&req, env.prop_dovi_rpu, 0);
	atomic_req_disable_plane(&req, &env.vd1);
	if (env.vd2.found)
		atomic_req_disable_plane(&req, &env.vd2);
	if (env.osd1.found) {
		if (env.osd1.saved_fb_id && env.osd1.saved_crtc_id == env.crtc_id) {
			atomic_req_begin_obj(&req, env.osd1.id);
			atomic_req_add(&req, env.osd1.prop_fb_id, env.osd1.saved_fb_id);
			atomic_req_add(&req, env.osd1.prop_crtc_id, env.osd1.saved_crtc_id);
			atomic_req_add(&req, env.osd1.prop_src_x, env.osd1.saved_src_x);
			atomic_req_add(&req, env.osd1.prop_src_y, env.osd1.saved_src_y);
			atomic_req_add(&req, env.osd1.prop_src_w, env.osd1.saved_src_w);
			atomic_req_add(&req, env.osd1.prop_src_h, env.osd1.saved_src_h);
			atomic_req_add(&req, env.osd1.prop_crtc_x, env.osd1.saved_crtc_x);
			atomic_req_add(&req, env.osd1.prop_crtc_y, env.osd1.saved_crtc_y);
			atomic_req_add(&req, env.osd1.prop_crtc_w, env.osd1.saved_crtc_w);
			atomic_req_add(&req, env.osd1.prop_crtc_h, env.osd1.saved_crtc_h);
		} else {
			atomic_req_disable_plane(&req, &env.osd1);
		}
	}

	if (atomic_req_commit(fd, &req, DRM_MODE_ATOMIC_ALLOW_MODESET) < 0) {
		/* If saved OSD1 FB disappeared, retry disabling all planes cleanly */
		atomic_req_init(&req);
		atomic_req_begin_obj(&req, env.crtc_id);
		atomic_req_add(&req, env.prop_dovi_mode, off_val);
		atomic_req_add(&req, env.prop_dovi_rpu, 0);
		atomic_req_disable_plane(&req, &env.vd1);
		if (env.vd2.found)
			atomic_req_disable_plane(&req, &env.vd2);
		if (env.osd1.found)
			atomic_req_disable_plane(&req, &env.osd1);
		if (atomic_req_commit(fd, &req, DRM_MODE_ATOMIC_ALLOW_MODESET) < 0)
			perror("DRM_IOCTL_MODE_ATOMIC(teardown)");
	}

cleanup_early:
	destroy_blob(fd, &cur_rpu_blob);
	destroy_blob(fd, &mode_blob_id);
	destroy_dumb_fb(fd, &osd_fb);
	destroy_dumb_fb(fd, &vd2_fb);
	destroy_dumb_fb(fd, &vd1_fb);
	close(fd);
	rpu_stream_free(&rpus);
	return exit_rc;
}
