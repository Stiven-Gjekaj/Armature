// These tests operate on the phone. The Mac only builds them.

#import "AMTest.h"
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libswresample/swresample.h>

AM_TEST(test_ffmpeg_is_lgpl) {
    AM_EXPECT(strstr(avcodec_license(), "LGPL") != NULL);
}

AM_TEST(test_ffmpeg_has_the_audio_decoders) {
    enum AVCodecID ids[] = {AV_CODEC_ID_FLAC, AV_CODEC_ID_OPUS, AV_CODEC_ID_VORBIS, AV_CODEC_ID_APE, AV_CODEC_ID_WAVPACK};
    for (int i = 0; i < 5; i++) AM_EXPECT(avcodec_find_decoder(ids[i]) != NULL);
    for (NSString *name in @[ @"flac", @"ogg", @"ape", @"wv", @"matroska" ]) {
        AM_EXPECT(av_find_input_format(name.UTF8String) != NULL);
    }
}

AM_TEST(test_ffmpeg_opens_a_decoder) {
    AVCodecContext *context = avcodec_alloc_context3(avcodec_find_decoder(AV_CODEC_ID_VORBIS));
    AM_EXPECT(context != NULL);
    // Vorbis needs its headers, so a decoder without them must refuse to open.
    AM_EXPECT(avcodec_open2(context, NULL, NULL) < 0);
    avcodec_free_context(&context);
    AVCodecContext *opus = avcodec_alloc_context3(avcodec_find_decoder(AV_CODEC_ID_OPUS));
    opus->sample_rate = 48000;
    av_channel_layout_default(&opus->ch_layout, 2);
    AM_EQUAL_INT(avcodec_open2(opus, NULL, NULL), 0);
    avcodec_free_context(&opus);
}
