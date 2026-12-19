#define _GNU_SOURCE
#include <sys/stat.h>
#include <fcntl.h>
#include <errno.h>
#include <dirent.h>
#include <string.h>
#include <unistd.h>
#include <stdint.h>

enum {OTHER=1, DIRECTORY=2, LINK=3, FILE_KIND=4, PIPE_KIND=5, SOCKET_KIND=6};
enum {WIDTH=260, CAP=256};
static int mode(const struct stat *s) {
    if(S_ISDIR(s->st_mode)) return DIRECTORY;
    if(S_ISLNK(s->st_mode)) return LINK;
    if(S_ISREG(s->st_mode)) return FILE_KIND;
    if(S_ISFIFO(s->st_mode)) return PIPE_KIND;
    if(S_ISSOCK(s->st_mode)) return SOCKET_KIND;
    return OTHER;
}
static int stat_name(const char *path) {
    struct stat st;
    int n;
    do {n=fstatat(AT_FDCWD,path,&st,AT_SYMLINK_NOFOLLOW);} while(n<0&&errno==EINTR);
    return n<0?-errno:mode(&st);
}
static int path_with_name(char *path,int prefix,const char *name,int len) {
    if(prefix+len+1 >= 4096) return -ENAMETOOLONG;
    memcpy(path+prefix,name,(size_t)len+1);
    return 0;
}
static int read_inventory(const char *native,unsigned char *out,int need_type) {
    char path[4096];
    const int parent=(int)strlen(native);
    if(parent<2||parent>=4094||native[parent-1]=='/') return -EINVAL;
    memcpy(path,native,parent);
    path[parent]='/';
    const int prefix=parent+1;
    int fd; do { fd=openat(AT_FDCWD,native,O_DIRECTORY|O_CLOEXEC); } while(fd<0 && errno==EINTR);
    if(fd<0) return -errno;
    DIR *dir; do {dir=fdopendir(fd);} while(!dir && errno==EINTR);
    if(!dir){int failure=-errno;close(fd);return failure;}
    int count=0, code=0;
    while(1) {
        errno=0;
        const struct dirent *e=readdir(dir);
        if(!e) {code=-errno;break;}
        if(!strcmp(e->d_name,".")||!strcmp(e->d_name,"..")) continue;
        if(count==CAP) {code=-10001;break;}
        const int len=(int)strlen(e->d_name);
        if(len>255) {code=-ENAMETOOLONG;break;}
        unsigned char *row=out + count*WIDTH;
        row[0]=(unsigned char)len;
        int listed=e->d_type==DT_DIR?DIRECTORY:e->d_type==DT_LNK?LINK:OTHER;
        if(e->d_type==DT_UNKNOWN) {code=-10001;break;}
        for(int i=0;i<len;++i) {
            unsigned char c=(unsigned char)e->d_name[i];
            if(c<32 || c>126) {code=-10001;break;}
        }
        if(code<0)break;
        row[1]=(unsigned char)listed;
        memcpy(row+4,e->d_name,(size_t)len+1);
        ++count;
    }
    if(closedir(dir)<0 && (code==0 || code==-10001)) code=-errno;
    if(code<0) return code;
    // Keep listing and fresh type queries as two separate stages. No reuse of
    // the directory descriptor or d_type for the fresh type checks.
    if(!need_type) return count;
    for(int i=0;i<count;++i) {
        unsigned char *row=out+i*WIDTH;
        code=path_with_name(path,prefix,(const char *)row+4,row[0]);
        if(code<0) return code;
        int observed=stat_name(path);
        row[2]=observed<0?0:(unsigned char)observed;
        row[3]=observed<0?(unsigned char)(-observed):0;
    }
    return count;
}

int fused_inventory(const char *native,unsigned char *out) {
  return read_inventory(native,out,1);
}
int fused_absence_inventory(const char *native,unsigned char *out) {
  return read_inventory(native,out,0);
}
