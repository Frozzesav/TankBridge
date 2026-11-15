#ifndef AUDIO_RING_H
#define AUDIO_RING_H
#include <stdint.h>
typedef struct TBChannel TBChannel;
TBChannel *tb_create(void);
void tb_destroy(TBChannel *c);
void tb_rates(TBChannel *c, double input, double output);
void tb_gain(TBChannel *c, float gain);
float tb_level(TBChannel *c);
uint64_t tb_written(TBChannel *c);
uint64_t tb_rendered(TBChannel *c);
void tb_push(TBChannel *c, const float *a, const float *b, uint32_t count);
float tb_next(TBChannel *c);
float tb_limit(float value);

typedef struct TBInput TBInput;
TBInput *tb_input_create(uint32_t device, TBChannel *channel, int selection, double outputRate, int32_t *error);
int32_t tb_input_start(TBInput *input);
void tb_input_destroy(TBInput *input);
int32_t tb_input_error(TBInput *input);

#endif
