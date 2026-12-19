#define _GNU_SOURCE
#include <sys/stat.h>
#include <sys/syscall.h>
#include <linux/openat2.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>

int lab_walk_open(const unsigned char *bytes) {
    struct open_how how={.flags=O_PATH|O_CLOEXEC,.resolve=RESOLVE_NO_SYMLINKS};
    int fd;
    do {fd=syscall(SYS_openat2,AT_FDCWD,bytes,&how,sizeof(how));} while(fd<0 && errno==EINTR);
    if(fd<0) return -errno;
    struct stat st;
    int outcome;
    do {outcome=fstat(fd,&st);} while(outcome<0 && errno==EINTR);
    int result=outcome<0?-errno:S_ISDIR(st.st_mode)?2:S_ISREG(st.st_mode)?1:3;
    close(fd);
    return result;
}

/* Contract version for the laboratory helper compiled with directory.c. */
int archway_lab_fs_abi(void) { return 1; }
