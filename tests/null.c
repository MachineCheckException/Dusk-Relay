// Device-free adapter for ASan: no Cocoa / dynamic sdl2-compat initialization.
#include <stdint.h>
#include <time.h>
int64_t kd_open(int64_t w,int64_t h,int64_t hidden){return 0;}
int64_t kd_clock(void){return (int64_t)((double)clock()*1000000.0/CLOCKS_PER_SEC);}
int64_t kd_event(void){return 1024;}
int64_t kd_mouse(void){return 0;}
int64_t kd_audio(int64_t hz){return 0;}
int64_t kd_queued(void){return 0;}
void kd_queue(int16_t *p,int64_t frames){}
void kd_sleep(int64_t ms){}
void kd_present(uint32_t *p){}
void kd_capture(int64_t active){}
void kd_fullscreen(void){}
void kd_close(void){}
