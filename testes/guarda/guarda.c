// Imita o alocador do Android (Scudo): acima de 64 KB, mmap próprio, bloco no fim, página proibida em seguida.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <sys/mman.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <errno.h>
#define LIM 65536
#define PG 4096UL
#define MAG 0x5c0d05c0d05c0d0UL
extern void *__libc_malloc(size_t); extern void __libc_free(void*); extern void *__libc_realloc(void*,size_t); extern void *__libc_calloc(size_t,size_t);
typedef struct { void *base; size_t mapa; size_t tam; uint64_t mag; } Cab;   // na primeira página do mapa
#define N 65536
static void *volatile tab[N]; static Cab inf[N]; static volatile int tranca;
static void L(){ while(__sync_lock_test_and_set(&tranca,1)); } static void U(){ __sync_lock_release(&tranca); }
static int acha(void*p){ unsigned h=((uintptr_t)p>>4)*2654435761u%N; for(int i=0;i<N;i++){unsigned k=(h+i)%N; if(tab[k]==p) return k; if(!tab[k]) return -1;} return -1; }
static void *grande(size_t n,size_t al){ if(al<16)al=16; size_t m=((n+al+PG-1)&~(PG-1)); char*b=mmap(0,m+PG,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS,-1,0); if(b==MAP_FAILED){errno=ENOMEM;return 0;} mprotect(b+m,PG,PROT_NONE);
 char*p=(char*)(((uintptr_t)b+m-n)&~(al-1)); L(); unsigned h=((uintptr_t)p>>4)*2654435761u%N; for(int i=0;i<N;i++){unsigned k=(h+i)%N; if(!tab[k]||tab[k]==(void*)1){inf[k]=(Cab){b,m+PG,n,MAG};tab[k]=p;break;}} U(); return p; }
static int solta(void*p,Cab*o){ if((uintptr_t)p<65536) return 0; L(); int k=acha(p); if(k>=0){*o=inf[k];tab[k]=(void*)1;} U(); return k>=0; }
void *malloc(size_t n){ return n>LIM?grande(n,16):__libc_malloc(n); }
void free(void*p){ if(!p)return; Cab c; if(solta(p,&c)){munmap(c.base,c.mapa);return;} __libc_free(p); }
void *calloc(size_t a,size_t b){ size_t n=a*b; return n>LIM?grande(n,16):__libc_calloc(a,b); }
void *realloc(void*p,size_t n){ if(!p)return malloc(n); L(); int k=acha(p); size_t v=k>=0?inf[k].tam:0; U();
 if(k<0&&n<=LIM) return __libc_realloc(p,n); extern size_t malloc_usable_size(void*); if(k<0) v=malloc_usable_size(p); void*q=malloc(n); if(!q)return 0; memcpy(q,p,v<n?v:n); free(p); return q; }
