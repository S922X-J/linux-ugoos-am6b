// SPDX-License-Identifier: GPL-2.0-only
/*
 * vdec-test - Stateful V4L2 M2M HEVC hardware decode test for meson-vdec
 *
 * Supports single-instance (NM12 / AM21 / AM10 10-bit scatter FBC) and
 * concurrent dual-instance (--dual) decoding for Patch 0062 & Patch 0065
 * (meson_vdec.hevc_multi=1) hardware verification.
 */

#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <linux/videodev2.h>

struct au {
	const uint8_t *data;
	size_t len;
};

static int split_aus(const uint8_t *buf, size_t len, struct au *aus, int max_aus)
{
	int n = 0;
	size_t start = 0;
	int have_start = 0;

	for (size_t i = 0; i + 5 < len; i++) {
		if (buf[i] == 0 && buf[i + 1] == 0 && buf[i + 2] == 0 &&
		    buf[i + 3] == 1 && buf[i + 4] == 0x46) {
			if (have_start && n < max_aus) {
				aus[n].data = buf + start;
				aus[n].len = i - start;
				n++;
			}
			start = i;
			have_start = 1;
		}
	}
	if (have_start && start < len && n < max_aus) {
		aus[n].data = buf + start;
		aus[n].len = len - start;
		n++;
	}
	if (n == 0 && len > 0) {
		aus[0].data = buf;
		aus[0].len = len;
		n = 1;
	}
	return n;
}

struct run_cfg {
	const char *tag;
	const char *file;
	uint32_t width;
	uint32_t height;
	uint32_t cap_fourcc;
	int cap_bufs;
	int decoded;
	int rc;
};

static int setup_capture(int fd, struct run_cfg *cfg, int *ncap_out,
			 int *cap_planes_out, void *cap_map[24][2],
			 size_t cap_len[24][2])
{
	struct v4l2_format cfmt = { .type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE };
	struct v4l2_control min_buf = { .id = V4L2_CID_MIN_BUFFERS_FOR_CAPTURE };
	struct v4l2_requestbuffers req = { 0 };
	enum v4l2_buf_type t_cap = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
	int cap_planes, want, ncap;

	if (ioctl(fd, VIDIOC_G_FMT, &cfmt) < 0) {
		perror("G_FMT CAP");
		return -1;
	}
	cfmt.fmt.pix_mp.pixelformat = cfg->cap_fourcc;
	if (ioctl(fd, VIDIOC_S_FMT, &cfmt) < 0) {
		perror("S_FMT CAP");
		return -1;
	}
	cap_planes = cfmt.fmt.pix_mp.num_planes;
	printf("[%s] CAPTURE fmt: %ux%u fcc=%c%c%c%c planes=%d p0=%u p1=%u\n",
	       cfg->tag, cfmt.fmt.pix_mp.width, cfmt.fmt.pix_mp.height,
	       cfmt.fmt.pix_mp.pixelformat & 0xff,
	       (cfmt.fmt.pix_mp.pixelformat >> 8) & 0xff,
	       (cfmt.fmt.pix_mp.pixelformat >> 16) & 0xff,
	       (cfmt.fmt.pix_mp.pixelformat >> 24) & 0xff,
	       cap_planes, cfmt.fmt.pix_mp.plane_fmt[0].sizeimage,
	       cap_planes > 1 ? cfmt.fmt.pix_mp.plane_fmt[1].sizeimage : 0);

	if (ioctl(fd, VIDIOC_G_CTRL, &min_buf) < 0)
		min_buf.value = 8;
	if (cfg->cap_bufs > 0)
		want = cfg->cap_bufs;
	else
		want = min_buf.value + 2;
	if (want < min_buf.value)
		want = min_buf.value;
	if (want > 24)
		want = 24;

	req.count = (uint32_t)want;
	req.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
	req.memory = V4L2_MEMORY_MMAP;
	if (ioctl(fd, VIDIOC_REQBUFS, &req) < 0) {
		perror("REQBUFS CAP");
		return -1;
	}
	ncap = (int)req.count;
	for (int i = 0; i < ncap; i++) {
		struct v4l2_plane pls[2] = { { 0 } };
		struct v4l2_buffer b = {
			.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE,
			.memory = V4L2_MEMORY_MMAP,
			.index = i,
			.length = cap_planes,
			.m.planes = pls,
		};
		if (ioctl(fd, VIDIOC_QUERYBUF, &b) < 0) {
			perror("QUERYBUF CAP");
			return -1;
		}
		for (int p = 0; p < cap_planes; p++) {
			cap_len[i][p] = pls[p].length;
			cap_map[i][p] = mmap(NULL, pls[p].length,
					     PROT_READ | PROT_WRITE, MAP_SHARED,
					     fd, pls[p].m.mem_offset);
		}
		if (ioctl(fd, VIDIOC_QBUF, &b) < 0) {
			perror("QBUF CAP");
			return -1;
		}
	}
	if (ioctl(fd, VIDIOC_STREAMON, &t_cap) < 0) {
		perror("STREAMON CAP");
		return -1;
	}
	*ncap_out = ncap;
	*cap_planes_out = cap_planes;
	return 0;
}

static void teardown_capture(int fd, int *ncap, int cap_planes,
			     void *cap_map[24][2], size_t cap_len[24][2])
{
	enum v4l2_buf_type t_cap = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
	struct v4l2_requestbuffers req = {
		.count = 0,
		.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE,
		.memory = V4L2_MEMORY_MMAP,
	};

	if (*ncap <= 0)
		return;
	ioctl(fd, VIDIOC_STREAMOFF, &t_cap);
	for (int i = 0; i < *ncap; i++) {
		for (int p = 0; p < cap_planes; p++) {
			if (cap_map[i][p] && cap_map[i][p] != MAP_FAILED)
				munmap(cap_map[i][p], cap_len[i][p]);
			cap_map[i][p] = NULL;
			cap_len[i][p] = 0;
		}
	}
	ioctl(fd, VIDIOC_REQBUFS, &req);
	*ncap = 0;
}

static int run_decode(struct run_cfg *cfg)
{
	FILE *fp = fopen(cfg->file, "rb");
	uint8_t *fbuf;
	size_t flen;
	struct au aus[64];
	int naus, fd, nout;
	struct v4l2_event_subscription sub = { .type = V4L2_EVENT_EOS };
	struct v4l2_format ofmt = { 0 };
	struct v4l2_requestbuffers req = {
		.count = 4,
		.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE,
		.memory = V4L2_MEMORY_MMAP,
	};
	void *out_map[8] = { 0 };
	size_t out_len[8] = { 0 };
	void *cap_map[24][2] = { { 0 } };
	size_t cap_len[24][2] = { { 0 } };
	enum v4l2_buf_type t_out = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE;
	int next_au = 0, ncap = 0, cap_planes = 1;
	int stop_sent = 0, decoded = 0, eos = 0, idle_polls = 0;

	if (!fp) {
		perror(cfg->file);
		cfg->rc = -1;
		return -1;
	}
	fseek(fp, 0, SEEK_END);
	flen = (size_t)ftell(fp);
	fseek(fp, 0, SEEK_SET);
	fbuf = malloc(flen);
	if (!fbuf || fread(fbuf, 1, flen, fp) != flen) {
		perror("read");
		fclose(fp);
		free(fbuf);
		cfg->rc = -1;
		return -1;
	}
	fclose(fp);

	naus = split_aus(fbuf, flen, aus, 64);
	printf("[%s] file=%s (%zu B, %d AUs) target=%ux%u fourcc=%c%c%c%c\n",
	       cfg->tag, cfg->file, flen, naus, cfg->width, cfg->height,
	       cfg->cap_fourcc & 0xff, (cfg->cap_fourcc >> 8) & 0xff,
	       (cfg->cap_fourcc >> 16) & 0xff, (cfg->cap_fourcc >> 24) & 0xff);

	fd = open("/dev/video0", O_RDWR | O_NONBLOCK);
	if (fd < 0) {
		perror("open /dev/video0");
		free(fbuf);
		cfg->rc = -1;
		return -1;
	}

	ioctl(fd, VIDIOC_SUBSCRIBE_EVENT, &sub);
	sub.type = V4L2_EVENT_SOURCE_CHANGE;
	ioctl(fd, VIDIOC_SUBSCRIBE_EVENT, &sub);

	ofmt.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE;
	ofmt.fmt.pix_mp.width = cfg->width;
	ofmt.fmt.pix_mp.height = cfg->height;
	ofmt.fmt.pix_mp.pixelformat = V4L2_PIX_FMT_HEVC;
	ofmt.fmt.pix_mp.num_planes = 1;
	ofmt.fmt.pix_mp.plane_fmt[0].sizeimage = 1024 * 1024;
	if (ioctl(fd, VIDIOC_S_FMT, &ofmt) < 0) {
		perror("S_FMT OUTPUT");
		close(fd);
		free(fbuf);
		cfg->rc = -1;
		return -1;
	}

	if (ioctl(fd, VIDIOC_REQBUFS, &req) < 0) {
		perror("REQBUFS OUT");
		close(fd);
		free(fbuf);
		cfg->rc = -1;
		return -1;
	}
	nout = (int)req.count;
	for (int i = 0; i < nout; i++) {
		struct v4l2_plane pl = { 0 };
		struct v4l2_buffer b = {
			.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE,
			.memory = V4L2_MEMORY_MMAP,
			.index = i,
			.length = 1,
			.m.planes = &pl,
		};
		if (ioctl(fd, VIDIOC_QUERYBUF, &b) < 0) {
			perror("QUERYBUF OUT");
			close(fd);
			free(fbuf);
			cfg->rc = -1;
			return -1;
		}
		out_len[i] = pl.length;
		out_map[i] = mmap(NULL, pl.length, PROT_READ | PROT_WRITE,
				  MAP_SHARED, fd, pl.m.mem_offset);
	}

	for (int i = 0; i < nout && next_au < naus; i++, next_au++) {
		struct v4l2_plane pl = { 0 };
		struct v4l2_buffer b = {
			.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE,
			.memory = V4L2_MEMORY_MMAP,
			.index = i,
			.length = 1,
			.m.planes = &pl,
		};
		memcpy(out_map[i], aus[next_au].data, aus[next_au].len);
		pl.bytesused = (uint32_t)aus[next_au].len;
		b.timestamp.tv_sec = next_au;
		if (ioctl(fd, VIDIOC_QBUF, &b) < 0) {
			perror("QBUF OUT");
			close(fd);
			free(fbuf);
			cfg->rc = -1;
			return -1;
		}
	}

	if (ioctl(fd, VIDIOC_STREAMON, &t_out) < 0) {
		perror("STREAMON OUT");
		close(fd);
		free(fbuf);
		cfg->rc = -1;
		return -1;
	}

	while (!eos && idle_polls < 20) {
		short evs = POLLIN | POLLPRI | ((next_au < naus) ? POLLOUT : 0);
		struct pollfd pfd = { .fd = fd, .events = evs };
		int pr = poll(&pfd, 1, 200);

		if (pr <= 0) {
			idle_polls++;
			if (!stop_sent && next_au >= naus && ncap > 0) {
				struct v4l2_decoder_cmd cmd = {
					.cmd = V4L2_DEC_CMD_STOP,
				};
				ioctl(fd, VIDIOC_DECODER_CMD, &cmd);
				stop_sent = 1;
			}
			continue;
		}
		idle_polls = 0;
		if (pfd.revents & POLLPRI) {
			struct v4l2_event ev = { 0 };
			if (ioctl(fd, VIDIOC_DQEVENT, &ev) == 0) {
				printf("[%s] EVENT type=%u\n", cfg->tag, ev.type);
				if (ev.type == V4L2_EVENT_SOURCE_CHANGE) {
					teardown_capture(fd, &ncap, cap_planes,
							 cap_map, cap_len);
					if (setup_capture(fd, cfg, &ncap,
							  &cap_planes, cap_map,
							  cap_len) < 0)
						break;
				}
			}
		}
		if (pfd.revents & POLLOUT) {
			struct v4l2_plane pl = { 0 };
			struct v4l2_buffer b = {
				.type = V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE,
				.memory = V4L2_MEMORY_MMAP,
				.length = 1,
				.m.planes = &pl,
			};
			if (ioctl(fd, VIDIOC_DQBUF, &b) == 0) {
				if (next_au < naus) {
					memcpy(out_map[b.index],
					       aus[next_au].data,
					       aus[next_au].len);
					pl.bytesused = (uint32_t)aus[next_au].len;
					b.timestamp.tv_sec = next_au;
					next_au++;
					ioctl(fd, VIDIOC_QBUF, &b);
				} else if (!stop_sent && ncap > 0) {
					struct v4l2_decoder_cmd cmd = {
						.cmd = V4L2_DEC_CMD_STOP,
					};
					ioctl(fd, VIDIOC_DECODER_CMD, &cmd);
					stop_sent = 1;
				}
			}
		}
		if ((pfd.revents & POLLIN) && ncap > 0) {
			struct v4l2_plane pls[2] = { { 0 } };
			struct v4l2_buffer b = {
				.type = V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE,
				.memory = V4L2_MEMORY_MMAP,
				.length = cap_planes,
				.m.planes = pls,
			};
			if (ioctl(fd, VIDIOC_DQBUF, &b) == 0) {
				if (b.flags & V4L2_BUF_FLAG_LAST)
					eos = 1;
				if (pls[0].bytesused > 0) {
					const uint32_t *u32 = cap_map[b.index][0];
					size_t nz = 0;
					size_t words = pls[0].bytesused / 4;

					if (words > 4096)
						words = 4096;
					for (size_t k = 0; k < words; k++)
						if (u32[k])
							nz++;
					if (decoded < 3)
						printf("[%s] FRAME #%d: idx=%u bytes=%u ts=%ld nz=%zu w0=0x%08x w1=0x%08x\n",
						       cfg->tag, decoded, b.index,
						       pls[0].bytesused,
						       (long)b.timestamp.tv_sec,
						       nz, u32[0], u32[1]);
					decoded++;
				}
				if (!eos)
					ioctl(fd, VIDIOC_QBUF, &b);
			}
		}
	}

	ioctl(fd, VIDIOC_STREAMOFF, &t_out);
	teardown_capture(fd, &ncap, cap_planes, cap_map, cap_len);
	for (int i = 0; i < nout; i++)
		if (out_map[i] && out_map[i] != MAP_FAILED)
			munmap(out_map[i], out_len[i]);
	close(fd);
	free(fbuf);
	printf("[%s] DONE: decoded=%d/%d eos=%d\n", cfg->tag, decoded, naus, eos);
	cfg->decoded = decoded;
	cfg->rc = (decoded == naus) ? 0 : 1;
	return cfg->rc;
}

static void *thread_fn(void *arg)
{
	run_decode(arg);
	return NULL;
}

static uint32_t parse_fourcc(const char *s)
{
	return v4l2_fourcc(s[0], s[1], s[2], s[3]);
}

int main(int argc, char **argv)
{
	int cap_bufs = 0;
	int argi = 1;

	if (argi + 1 < argc && strcmp(argv[argi], "--bufs") == 0) {
		cap_bufs = atoi(argv[argi + 1]);
		argi += 2;
	}
	if (argc - argi == 4) {
		struct run_cfg c = {
			.tag = "SINGLE",
			.file = argv[argi],
			.width = (uint32_t)atoi(argv[argi + 1]),
			.height = (uint32_t)atoi(argv[argi + 2]),
			.cap_fourcc = parse_fourcc(argv[argi + 3]),
			.cap_bufs = cap_bufs,
		};
		return run_decode(&c);
	}
	if (argc - argi == 9 && strcmp(argv[argi], "--dual") == 0) {
		struct run_cfg c1 = {
			.tag = "INST-1",
			.file = argv[argi + 1],
			.width = (uint32_t)atoi(argv[argi + 2]),
			.height = (uint32_t)atoi(argv[argi + 3]),
			.cap_fourcc = parse_fourcc(argv[argi + 4]),
			.cap_bufs = cap_bufs,
		};
		struct run_cfg c2 = {
			.tag = "INST-2",
			.file = argv[argi + 5],
			.width = (uint32_t)atoi(argv[argi + 6]),
			.height = (uint32_t)atoi(argv[argi + 7]),
			.cap_fourcc = parse_fourcc(argv[argi + 8]),
			.cap_bufs = cap_bufs,
		};
		pthread_t t1, t2;

		pthread_create(&t1, NULL, thread_fn, &c1);
		pthread_create(&t2, NULL, thread_fn, &c2);
		pthread_join(t1, NULL);
		pthread_join(t2, NULL);
		return (c1.rc == 0 && c2.rc == 0) ? 0 : 1;
	}
	fprintf(stderr,
		"Usage: %s [--bufs N] <file> <w> <h> <NM12|AM10|AM21>\n"
		"       %s [--bufs N] --dual <f1> <w1> <h1> <fcc1> <f2> <w2> <h2> <fcc2>\n",
		argv[0], argv[0]);
	return 2;
}
