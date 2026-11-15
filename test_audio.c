#include "AudioRing.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
static void test_rate(double input) {
    TBChannel *c=tb_create(); tb_rates(c,input,48000);tb_gain(c,1);
    float samples[2048]; int crossings=0;float last=0;double energy=0;int measured=0;
    long frame=0;
    for(int block=0;block<6000;block++) {
        int n=(int)(input/100);
        for(int i=0;i<n;i++,frame++)samples[i]=0.5f*sinf(2*3.141592653589793*440*frame/input);
        tb_push(c,samples,0,n);
        for(int i=0;i<480;i++) {float v=tb_next(c);assert(isfinite(v));assert(fabsf(v)<=0.501);if(block>=100){if(last<0&&v>=0)crossings++;energy+=v*v;measured++;}last=v;}
    }
    double frequency=(double)crossings/(measured/48000.0),rms=sqrt(energy/measured);
    assert(fabs(frequency-440)<2.0);assert(rms>0.34&&rms<0.36);
    tb_gain(c,0);for(int i=0;i<1000;i++)assert(tb_next(c)==0);
    tb_destroy(c);printf("PASS %.0f → 48000 Hz, 60 seconds: %.2f Hz, RMS %.3f, mute OK\n",input,frequency,rms);
}
int main(void){test_rate(44100);test_rate(48000);test_rate(96000);assert(tb_limit(2)==0.98f);assert(tb_limit(-2)==-0.98f);puts("PASS limiter");}
