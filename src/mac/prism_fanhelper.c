// Small privileged helper for Apple Silicon SMC fan writes. It is installed
// once as a root-owned setuid binary after the user authorizes it, and only
// accepts validated fan index / RPM arguments (no arbitrary SMC keys).
//
// In daemon mode it keeps one root SMC connection open for the lifetime of the
// app connection. M4 firmware needs Ftst=1 and a multi-second mode transition
// while thermalmonitord yields control; if the helper exits immediately,
// thermalmonitord reclaims the fan within seconds. Closing the app socket makes
// the daemon restore automatic mode and exit.
#include <errno.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/un.h>
#include <unistd.h>
#include "smc_shim.c"

static void fan_socket_path(uid_t uid, char *out, size_t cap) {
    snprintf(out, cap, "/tmp/com.rbalage.prism.fanhelper.%u.sock", (unsigned)uid);
}

static volatile sig_atomic_t g_stop_requested = 0;
static void handle_stop_signal(int sig) {
    (void)sig;
    g_stop_requested = 1;
}

static int write_all(int fd, const char *buf, size_t len) {
    size_t off = 0;
    while (off < len) {
        ssize_t n = send(fd, buf + off, len - off, 0);
        if (n < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        off += (size_t)n;
    }
    return 0;
}

static int read_command_line(int fd, char *line, size_t cap) {
    size_t len = 0;
    while (len + 1 < cap) {
        if (g_stop_requested) return -1;
        char c = 0;
        ssize_t n = recv(fd, &c, 1, 0);
        if (n == 0) return 0;
        if (n < 0) {
            if (errno == EINTR) {
                if (g_stop_requested) return -1;
                continue;
            }
            return -1;
        }
        if (c == '\n') {
            line[len] = '\0';
            return 1;
        }
        line[len++] = c;
    }
    return -1;
}

static void send_reply(int fd, int rc) {
    char msg[40];
    if (rc == 0) snprintf(msg, sizeof(msg), "OK\n");
    else snprintf(msg, sizeof(msg), "ERR %d\n", rc);
    (void)write_all(fd, msg, strlen(msg));
}

static int serve_connection(int client, uint32_t smc) {
    char line[128];
    for (;;) {
        if (g_stop_requested) break;
        int got = read_command_line(client, line, sizeof(line));
        if (got <= 0) break;
        if (strncmp(line, "WRITE ", 6) == 0) {
            int index = -1;
            float rpm = 0.0f;
            if (sscanf(line + 6, "%d %f", &index, &rpm) == 2 &&
                index >= 0 && index < 8 && isfinite(rpm) && rpm <= 10000.0f) {
                int rc = prism_smc_set_target(smc, index, rpm);
                send_reply(client, rc);
            } else {
                send_reply(client, PRISM_SMC_ERR_INVALID);
            }
        } else if (strcmp(line, "RESTORE") == 0) {
            int rc = prism_smc_restore_all_auto(smc);
            send_reply(client, rc);
        } else if (strcmp(line, "PING") == 0) {
            send_reply(client, 0);
        } else {
            send_reply(client, PRISM_SMC_ERR_INVALID);
        }
    }
    // Always release on disconnect, even after a partial failed write, so
    // thermalmonitord never keeps a manual mode / Ftst flag we left behind.
    (void)prism_smc_restore_all_auto(smc);
    return 0;
}

static int run_daemon(uid_t real_uid, gid_t real_gid) {
    char path[160];
    char lock_path[180];
    fan_socket_path(real_uid, path, sizeof(path));
    snprintf(lock_path, sizeof(lock_path), "%s.lock", path);

    int lock_fd = open(lock_path, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (lock_fd < 0) return 1;
    struct stat lock_st;
    if (fstat(lock_fd, &lock_st) != 0 || !S_ISREG(lock_st.st_mode) ||
        (lock_st.st_uid != 0 && lock_st.st_uid != real_uid)) {
        close(lock_fd);
        return 1;
    }
    (void)fchmod(lock_fd, 0600);
    if (flock(lock_fd, LOCK_EX | LOCK_NB) != 0) {
        close(lock_fd);
        return 0; // another daemon already owns this user's socket
    }

    uint32_t smc = prism_smc_open();
    if (smc == 0) {
        close(lock_fd);
        return 2;
    }

    (void)unlink(path);
    int server = socket(AF_UNIX, SOCK_STREAM, 0);
    if (server < 0) {
        prism_smc_close(smc);
        close(lock_fd);
        return 3;
    }
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    snprintf(addr.sun_path, sizeof(addr.sun_path), "%s", path);
    mode_t old_umask = umask(0177); // socket is created 0600, so chown cannot race a chmod
    int bind_ok = bind(server, (struct sockaddr *)&addr, sizeof(addr));
    umask(old_umask);
    if (bind_ok != 0 || chown(path, real_uid, real_gid) != 0 || listen(server, 4) != 0) {
        close(server);
        (void)unlink(path);
        prism_smc_close(smc);
        close(lock_fd);
        return 4;
    }

    int client = -1;
    while (client < 0 && !g_stop_requested) {
        int fd = accept(server, NULL, NULL);
        if (fd < 0) {
            if (errno == EINTR) continue;
            break;
        }
        uid_t peer_uid = 0;
        gid_t peer_gid = 0;
        if (getpeereid(fd, &peer_uid, &peer_gid) == 0 && peer_uid == real_uid) {
            client = fd;
        } else {
            close(fd);
        }
    }
    if (client >= 0) {
        (void)serve_connection(client, smc);
        close(client);
    }
    close(server);
    (void)unlink(path);
    prism_smc_close(smc);
    close(lock_fd);
    return 0;
}

int main(int argc, char **argv) {
    if (argc >= 2 && strcmp(argv[1], "daemon") == 0) {
        uid_t real_uid = getuid();
        gid_t real_gid = getgid();
        if (geteuid() != 0) return 5;
        pid_t pid = fork();
        if (pid < 0) return 1;
        if (pid > 0) return 0;
        (void)setsid();
        (void)chdir("/");
        int devnull = open("/dev/null", O_RDWR);
        if (devnull >= 0) {
            dup2(devnull, STDIN_FILENO);
            dup2(devnull, STDOUT_FILENO);
            dup2(devnull, STDERR_FILENO);
            if (devnull > STDERR_FILENO) close(devnull);
        }
        signal(SIGPIPE, SIG_IGN);
        struct sigaction sa;
        memset(&sa, 0, sizeof(sa));
        sa.sa_handler = handle_stop_signal;
        sigemptyset(&sa.sa_mask);
        sa.sa_flags = 0; // interrupt accept/recv so cleanup runs promptly
        sigaction(SIGTERM, &sa, NULL);
        sigaction(SIGINT, &sa, NULL);
        sigaction(SIGHUP, &sa, NULL);
        return run_daemon(real_uid, real_gid);
    }

    // One-shot CLI commands are kept for diagnostics and smoke tests, but the
    // setuid binary must not let arbitrary local users bypass the per-uid daemon
    // socket check; only invoke these directly as real root.
    if (argc < 2) return 2;
    if (getuid() != 0) return 2;
    if (strcmp(argv[1], "restore") == 0) {
        uint32_t handle = prism_smc_open();
        if (handle == 0) return 3;
        int rc = prism_smc_restore_all_auto(handle);
        prism_smc_close(handle);
        return rc == 0 ? 0 : 4;
    }
    if (strcmp(argv[1], "write") == 0 && argc == 4) {
        char *end = NULL;
        long index = strtol(argv[2], &end, 10);
        if (end == NULL || *end != '\0' || index < 0 || index >= PRISM_SMC_MAX_FANS) return 2;
        end = NULL;
        float rpm = strtof(argv[3], &end);
        if (end == NULL || *end != '\0' || !isfinite(rpm)) return 2;
        if (rpm > 10000.0f) rpm = 10000.0f;
        uint32_t handle = prism_smc_open();
        if (handle == 0) return 3;
        int rc = prism_smc_set_target(handle, (int32_t)index, rpm);
        prism_smc_close(handle);
        return rc == 0 ? 0 : 4;
    }
    return 2;
}
