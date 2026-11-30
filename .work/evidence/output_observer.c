/* ABI boundary for Debian wlroots 0.15.1. Installed only in the private sway. */
#define _GNU_SOURCE
#define WLR_USE_UNSTABLE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/time.h>
#include <unistd.h>
#include <wlr/types/wlr_output.h>

static struct observation {
    struct wl_listener frame, present, commit, destroy;
} watch[2];
static unsigned count;

static double ms(const struct timespec *t) {
    return t ? 1000.0 * t->tv_sec + t->tv_nsec / 1.e6 : -1.0;
}
static double now(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) abort();
    return ms(&t);
}
static void frame(struct wl_listener *l, void *data) {
    struct wlr_output *o = data;
    fprintf(stderr, "OBS FRAME %s %.3f last_commit=%u\n", o->name, now(), o->commit_seq);
}
static void present(struct wl_listener *l, void *data) {
    struct wlr_output_event_present *e = data;
    fprintf(stderr, "OBS PRESENT %s %u %.3f %d when=%.3f flags=%u\n",
        e->output->name, e->commit_seq, now(), e->presented, ms(e->when), e->flags);
}
static void commit(struct wl_listener *l, void *data) {
    struct wlr_output_event_commit *e = data;
    struct wlr_buffer *b = e->buffer;
    fprintf(stderr, "OBS COMMIT %s %u %.3f fields=%u buffer=%d\n",
        e->output->name, e->output->commit_seq, now(), e->committed, b != NULL);
    if (!b) return;
    void *pixels;
    uint32_t format;
    size_t stride;
    if (!wlr_buffer_begin_data_ptr_access(b, WLR_BUFFER_DATA_PTR_ACCESS_READ,
                                         &pixels, &format, &stride)) abort();
    char path[1024];
    if (snprintf(path, sizeof(path), "%s/%s-%05u.raw", getenv("OBS_RAW"),
                 e->output->name, e->output->commit_seq) >= sizeof(path)) abort();
    FILE *f = fopen(path, "wbx");
    if (!f || fwrite(pixels, stride, b->height, f) != (size_t)b->height || fclose(f)) abort();
    wlr_buffer_end_data_ptr_access(b);
    fprintf(stderr, "OBS CAPTURE %s %u %.3f %dx%d %zu %08x\n",
        e->output->name, e->output->commit_seq, now(), b->width, b->height, stride, format);
}
static void destroy(struct wl_listener *l, void *data) {
    struct observation *o = wl_container_of(l, o, destroy);
    wl_list_remove(&o->frame.link);
    wl_list_remove(&o->present.link);
    wl_list_remove(&o->commit.link);
    wl_list_remove(&o->destroy.link);
}
bool wlr_output_init_render(struct wlr_output *o, struct wlr_allocator *a, struct wlr_renderer *r) {
    bool (*init)(struct wlr_output *, struct wlr_allocator *, struct wlr_renderer *) =
        dlsym(RTLD_NEXT, "wlr_output_init_render");
    if (!init || count >= 2) abort();
    if (!init(o, a, r)) return false;
    watch[count].frame.notify = frame;
    watch[count].commit.notify = commit;
    watch[count].present.notify = present;
    wl_signal_add(&o->events.frame, &watch[count].frame);
    wl_signal_add(&o->events.commit, &watch[count].commit);
    wl_signal_add(&o->events.present, &watch[count].present);
    watch[count].destroy.notify = destroy;
    wl_signal_add(&o->events.destroy, &watch[count].destroy);
    ++count;
    fprintf(stderr, "OBS REGISTER %s %.3f\n", o->name, now());
    return true;
}
