#include "AudioRing.h"
#include <stdatomic.h>
#include <stdlib.h>
#include <math.h>
#define CAP 32768
struct TBChannel {
    float data[CAP];
    _Atomic uint64_t read, write, received, rendered;
    _Atomic float gain, peak;
    double ratio, phase;
    int primed;
};
TBChannel *tb_create(void) { TBChannel *c=calloc(1,sizeof(TBChannel)); if(c){ atomic_init(&c->received,0);atomic_init(&c->rendered,0);atomic_init(&c->read,0);atomic_init(&c->write,0);atomic_init(&c->gain,0.7f);atomic_init(&c->peak,0);c->ratio=1;} return c; }
void tb_destroy(TBChannel *c){free(c);}
void tb_rates(TBChannel *c,double in,double out){c->ratio=in/out;}
void tb_gain(TBChannel *c,float g){atomic_store_explicit(&c->gain,g,memory_order_relaxed);}
float tb_level(TBChannel *c){return atomic_exchange_explicit(&c->peak,0,memory_order_relaxed);}
uint64_t tb_written(TBChannel *c){return atomic_load(&c->received);}
uint64_t tb_rendered(TBChannel *c){return atomic_load(&c->rendered);}
void tb_push(TBChannel *c,const float *a,const float *b,uint32_t n){
    atomic_fetch_add_explicit(&c->received,n,memory_order_relaxed);
    uint64_t w=atomic_load_explicit(&c->write,memory_order_relaxed),r=atomic_load_explicit(&c->read,memory_order_acquire);
    float peak=0;
    for(uint32_t i=0;i<n;i++){float s=b?(a[i]+b[i])*0.5f:a[i];if(!isfinite(s))s=0;peak=fmaxf(peak,fabsf(s));if(w-r<CAP)c->data[(w++)%CAP]=s;}
    atomic_store_explicit(&c->write,w,memory_order_release);
    float old=atomic_load_explicit(&c->peak,memory_order_relaxed);
    while(old<peak&&!atomic_compare_exchange_weak_explicit(&c->peak,&old,peak,memory_order_relaxed,memory_order_relaxed)){}
}
float tb_next(TBChannel *c){
    atomic_fetch_add_explicit(&c->rendered,1,memory_order_relaxed);
    uint64_t r=atomic_load_explicit(&c->read,memory_order_relaxed),w=atomic_load_explicit(&c->write,memory_order_acquire),n=w-r;
    if(!c->primed){if(n<1024)return 0;c->primed=1;}
    if(n<4){c->primed=0;c->phase=0;return 0;}
    if(n>8192){r=w-2048;n=2048;c->phase=0;}
    float a=c->data[r%CAP],b=c->data[(r+1)%CAP];
    float value=(a+(b-a)*(float)c->phase)*atomic_load_explicit(&c->gain,memory_order_relaxed);
    double correction=fmax(-0.005,fmin(0.005,((double)n-1536)/300000.0));
    c->phase+=c->ratio*(1+correction);
    uint64_t advance=(uint64_t)c->phase;if(advance>n-2)advance=n-2;c->phase-=advance;
    atomic_store_explicit(&c->read,r+advance,memory_order_release);return value;
}
float tb_limit(float v){return fmaxf(-0.98f,fminf(0.98f,v));}
