#include "AudioRing.h"
#include <AudioUnit/AudioUnit.h>
#include <CoreAudio/CoreAudio.h>
#include <stdatomic.h>
#include <stdlib.h>
struct TBInput {
    AudioUnit unit;
    AudioBufferList *buffers;
    UInt32 channels, capacity;
    int selection;
    TBChannel *channel;
    _Atomic int32_t error;
};
static OSStatus receive(void *context,AudioUnitRenderActionFlags *flags,const AudioTimeStamp *time,UInt32 bus,UInt32 frames,AudioBufferList *unused){
    TBInput *p=context;
    if(frames>p->capacity){atomic_store(&p->error,kAudioUnitErr_TooManyFramesToProcess);return noErr;}
    for(UInt32 i=0;i<p->channels;i++)p->buffers->mBuffers[i].mDataByteSize=frames*sizeof(float);
    OSStatus status=AudioUnitRender(p->unit,flags,time,1,frames,p->buffers);
    if(status){atomic_store(&p->error,status);return noErr;}
    int first=p->selection? p->selection-1:0;
    const float *a=p->buffers->mBuffers[first].mData;
    const float *b=(!p->selection && p->channels>1)?p->buffers->mBuffers[1].mData:NULL;
    tb_push(p->channel,a,b,frames);return noErr;
}
void tb_input_destroy(TBInput *p){
    if(!p)return;
    if(p->unit){AudioOutputUnitStop(p->unit);AudioUnitUninitialize(p->unit);AudioComponentInstanceDispose(p->unit);}
    if(p->buffers){for(UInt32 i=0;i<p->channels;i++)free(p->buffers->mBuffers[i].mData);free(p->buffers);}
    free(p);
}
TBInput *tb_input_create(uint32_t device,TBChannel *channel,int selection,double outputRate,int32_t *error){
    TBInput *p=calloc(1,sizeof(TBInput));if(!p){*error=-108;return NULL;}
    p->channel=channel;p->selection=selection;atomic_init(&p->error,0);
    AudioComponentDescription description={kAudioUnitType_Output,kAudioUnitSubType_HALOutput,kAudioUnitManufacturer_Apple,0,0};
    AudioComponent component=AudioComponentFindNext(NULL,&description);
    OSStatus s=component?AudioComponentInstanceNew(component,&p->unit):-50;if(s)goto fail;
    UInt32 enabled=1,disabled=0;
    s=AudioUnitSetProperty(p->unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Input,1,&enabled,sizeof(enabled));if(s)goto fail;
    s=AudioUnitSetProperty(p->unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Output,0,&disabled,sizeof(disabled));if(s)goto fail;
    s=AudioUnitSetProperty(p->unit,kAudioOutputUnitProperty_CurrentDevice,kAudioUnitScope_Global,0,&device,sizeof(device));if(s)goto fail;
    AudioStreamBasicDescription hardware={0};UInt32 size=sizeof(hardware);
    s=AudioUnitGetProperty(p->unit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,1,&hardware,&size);if(s)goto fail;
    p->channels=hardware.mChannelsPerFrame;
    if(!p->channels||hardware.mSampleRate<=0||selection<0||selection>(int)p->channels){s=-50;goto fail;}
    AudioStreamBasicDescription format={0};format.mSampleRate=hardware.mSampleRate;format.mFormatID=kAudioFormatLinearPCM;
    format.mFormatFlags=kAudioFormatFlagsNativeFloatPacked|kAudioFormatFlagIsNonInterleaved;
    format.mBytesPerPacket=4;format.mFramesPerPacket=1;format.mBytesPerFrame=4;format.mChannelsPerFrame=p->channels;format.mBitsPerChannel=32;
    s=AudioUnitSetProperty(p->unit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,1,&format,sizeof(format));if(s)goto fail;
    tb_rates(channel,format.mSampleRate,outputRate);
    p->capacity=16384;
    s=AudioUnitSetProperty(p->unit,kAudioUnitProperty_MaximumFramesPerSlice,kAudioUnitScope_Global,0,&p->capacity,sizeof(p->capacity));if(s)goto fail;
    p->buffers=calloc(1,sizeof(AudioBufferList)+(p->channels-1)*sizeof(AudioBuffer));if(!p->buffers){s=-108;goto fail;}
    p->buffers->mNumberBuffers=p->channels;
    for(UInt32 i=0;i<p->channels;i++){
        p->buffers->mBuffers[i].mNumberChannels=1;p->buffers->mBuffers[i].mDataByteSize=p->capacity*sizeof(float);
        p->buffers->mBuffers[i].mData=calloc(p->capacity,sizeof(float));if(!p->buffers->mBuffers[i].mData){s=-108;goto fail;}
    }
    AURenderCallbackStruct callback={receive,p};
    s=AudioUnitSetProperty(p->unit,kAudioOutputUnitProperty_SetInputCallback,kAudioUnitScope_Global,0,&callback,sizeof(callback));if(s)goto fail;
    s=AudioUnitInitialize(p->unit);if(s)goto fail;
    *error=0;return p;
fail:
    *error=s;tb_input_destroy(p);return NULL;
}
int32_t tb_input_start(TBInput *p){return AudioOutputUnitStart(p->unit);}
int32_t tb_input_error(TBInput *p){return atomic_load(&p->error);}
