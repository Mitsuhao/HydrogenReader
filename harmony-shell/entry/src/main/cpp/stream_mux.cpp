#include <napi/native_api.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avdemuxer.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avmuxer.h>
#include <multimedia/player_framework/native_avsource.h>
#include <sys/stat.h>
#include <unistd.h>
#include <array>
#include <memory>

namespace {
constexpr int32_t MAX_SAMPLE_BYTES = 8 * 1024 * 1024;
constexpr int32_t MAX_OUTPUT_BYTES = 256 * 1024 * 1024;
using Source = std::unique_ptr<OH_AVSource, decltype(&OH_AVSource_Destroy)>;
using Demuxer = std::unique_ptr<OH_AVDemuxer, decltype(&OH_AVDemuxer_Destroy)>;
using Muxer = std::unique_ptr<OH_AVMuxer, decltype(&OH_AVMuxer_Destroy)>;
using Format = std::unique_ptr<OH_AVFormat, decltype(&OH_AVFormat_Destroy)>;
using Buffer = std::unique_ptr<OH_AVBuffer, decltype(&OH_AVBuffer_Destroy)>;

struct DisposableFd {
    int fd = -1;
    ~DisposableFd() { if (fd >= 0) close(fd); }
};

struct Work {
    napi_deferred deferred = nullptr;
    napi_async_work async = nullptr;
    std::array<DisposableFd, 2> inputs;
    DisposableFd output;
    uint32_t count = 0;
    bool audioOnly = false;
    int32_t maxBytes = 0;
    const char *error = nullptr;
};

struct Track {
    OH_AVDemuxer *reader = nullptr;
    uint32_t input = 0;
    int32_t output = -1;
    Buffer sample{nullptr, OH_AVBuffer_Destroy};
    OH_AVCodecBufferAttr attr{};
    uint32_t written = 0;
    bool eos = false;

    bool Read()
    {
        for (int32_t attempt = 0; attempt < 8; ++attempt) {
            if (OH_AVDemuxer_ReadSampleBuffer(reader, input, sample.get()) != AV_ERR_OK ||
                OH_AVBuffer_GetBufferAttr(sample.get(), &attr) != AV_ERR_OK) return false;
            eos = (attr.flags & AVCODEC_BUFFER_FLAGS_EOS) != 0;
            if (attr.size < 0 || attr.offset < 0 || attr.offset > MAX_SAMPLE_BYTES ||
                attr.size > MAX_SAMPLE_BYTES - attr.offset) return false;
            if (attr.size > 0 || eos) return true;
        }
        return false;
    }
};

bool AddTracks(OH_AVSource *source, OH_AVDemuxer *reader, OH_AVMuxer *writer, bool wantVideo, bool wantAudio,
    std::array<Track, 2> &tracks)
{
    Format description(OH_AVSource_GetSourceFormat(source), OH_AVFormat_Destroy);
    int32_t count = 0;
    if (!description || !OH_AVFormat_GetIntValue(description.get(), OH_MD_KEY_TRACK_COUNT, &count) ||
        count < 1 || count > 128) return false;
    for (int32_t index = 0; index < count; ++index) {
        Format format(OH_AVSource_GetTrackFormat(source, static_cast<uint32_t>(index)), OH_AVFormat_Destroy);
        int32_t type = -1;
        if (!format || !OH_AVFormat_GetIntValue(format.get(), OH_MD_KEY_TRACK_TYPE, &type)) continue;
        Track *track = nullptr;
        if (type == MEDIA_TYPE_VID && wantVideo) track = &tracks[0];
        if (type == MEDIA_TYPE_AUD && wantAudio) track = &tracks[1];
        if (track == nullptr || track->reader != nullptr) continue;
        if (OH_AVMuxer_AddTrack(writer, &track->output, format.get()) != AV_ERR_OK ||
            OH_AVDemuxer_SelectTrackByID(reader, static_cast<uint32_t>(index)) != AV_ERR_OK) return false;
        track->reader = reader;
        track->input = static_cast<uint32_t>(index);
        track->sample.reset(OH_AVBuffer_Create(MAX_SAMPLE_BYTES));
        if (!track->sample) return false;
    }
    return true;
}

bool TransferSamples(OH_AVMuxer *writer, std::array<Track, 2> &tracks, int fd, int32_t maxBytes)
{
    for (auto &track : tracks) {
        if (track.reader != nullptr && !track.Read()) return false;
    }
    for (uint32_t frames = 0; frames < 2000000; ++frames) {
        Track *next = nullptr;
        for (auto &track : tracks) {
            if (track.reader == nullptr || (track.eos && track.attr.size == 0)) continue;
            if (next == nullptr || track.attr.pts < next->attr.pts) next = &track;
        }
        if (next == nullptr) {
            for (const auto &track : tracks) {
                if (track.reader != nullptr && track.written == 0) return false;
            }
            return true;
        }
        const bool last = next->eos;
        if (last) {
            next->attr.flags &= ~static_cast<uint32_t>(AVCODEC_BUFFER_FLAGS_EOS);
            if (OH_AVBuffer_SetBufferAttr(next->sample.get(), &next->attr) != AV_ERR_OK) return false;
        }
        if (OH_AVMuxer_WriteSampleBuffer(writer, static_cast<uint32_t>(next->output), next->sample.get()) != AV_ERR_OK) {
            return false;
        }
        ++next->written;
        if ((frames % 128) == 0) {
            struct stat status{};
            if (fstat(fd, &status) != 0 || status.st_size > maxBytes) return false;
        }
        if (last) next->attr.size = 0;
        else if (!next->Read()) return false;
    }
    return false;
}

void Execute(napi_env, void *data)
{
    auto &work = *static_cast<Work *>(data);
    std::array<Source, 2> sources{{{nullptr, OH_AVSource_Destroy}, {nullptr, OH_AVSource_Destroy}}};
    std::array<Demuxer, 2> readers{{{nullptr, OH_AVDemuxer_Destroy}, {nullptr, OH_AVDemuxer_Destroy}}};
    Muxer writer(OH_AVMuxer_Create(work.output.fd, work.audioOnly ? AV_OUTPUT_FORMAT_M4A : AV_OUTPUT_FORMAT_MPEG_4),
        OH_AVMuxer_Destroy);
    work.error = "系统无法封装该媒体流的轨道或编码";
    if (!writer) return;
    std::array<Track, 2> tracks;
    for (uint32_t index = 0; index < work.count; ++index) {
        const int fd = work.inputs[index].fd;
        struct stat status{};
        if (fstat(fd, &status) != 0 || !S_ISREG(status.st_mode) || status.st_size <= 0 || status.st_size > work.maxBytes) return;
        sources[index].reset(OH_AVSource_CreateWithFD(fd, 0, status.st_size));
        if (!sources[index]) return;
        readers[index].reset(OH_AVDemuxer_CreateWithSource(sources[index].get()));
        const bool wantVideo = !work.audioOnly && index == 0;
        const bool wantAudio = work.count == 1 || index == 1;
        if (!readers[index] || !AddTracks(sources[index].get(), readers[index].get(), writer.get(), wantVideo, wantAudio, tracks)) return;
    }
    if (tracks[work.audioOnly ? 1 : 0].reader == nullptr || (work.count == 2 && tracks[1].reader == nullptr)) return;
    if (OH_AVMuxer_Start(writer.get()) != AV_ERR_OK) return;
    const bool written = TransferSamples(writer.get(), tracks, work.output.fd, work.maxBytes);
    const bool stopped = OH_AVMuxer_Stop(writer.get()) == AV_ERR_OK;
    if (written && stopped) work.error = nullptr;
}

void Complete(napi_env env, napi_status status, void *data)
{
    std::unique_ptr<Work> work(static_cast<Work *>(data));
    napi_value value;
    if (status == napi_ok && work->error == nullptr) {
        napi_get_undefined(env, &value);
        napi_resolve_deferred(env, work->deferred, value);
    } else {
        napi_value message;
        napi_create_string_utf8(env, work->error == nullptr ? "系统媒体封装已中断" : work->error, NAPI_AUTO_LENGTH, &message);
        napi_create_error(env, nullptr, message, &value);
        napi_reject_deferred(env, work->deferred, value);
    }
    napi_delete_async_work(env, work->async);
}

napi_value Remux(napi_env env, napi_callback_info info)
{
    size_t argc = 4;
    napi_value args[4];
    auto work = std::make_unique<Work>();
    int32_t output = -1;
    if (napi_get_cb_info(env, info, &argc, args, nullptr, nullptr) != napi_ok || argc != 4 ||
        napi_get_array_length(env, args[0], &work->count) != napi_ok || work->count < 1 || work->count > 2 ||
        napi_get_value_int32(env, args[1], &output) != napi_ok || output < 0 ||
        napi_get_value_bool(env, args[2], &work->audioOnly) != napi_ok ||
        napi_get_value_int32(env, args[3], &work->maxBytes) != napi_ok || work->maxBytes < 8 || work->maxBytes > MAX_OUTPUT_BYTES) {
        napi_throw_type_error(env, nullptr, "Invalid media mux parameters");
        return nullptr;
    }
    for (uint32_t index = 0; index < work->count; ++index) {
        napi_value value;
        int32_t fd = -1;
        if (napi_get_element(env, args[0], index, &value) != napi_ok ||
            napi_get_value_int32(env, value, &fd) != napi_ok || fd < 0 || fd == output || (work->inputs[index].fd = dup(fd)) < 0) {
            napi_throw_type_error(env, nullptr, "Invalid source media descriptor");
            return nullptr;
        }
    }
    work->output.fd = dup(output);
    napi_value name;
    napi_value promise;
    if (work->output.fd < 0 || napi_create_string_utf8(env, "offlineStreamMux", NAPI_AUTO_LENGTH, &name) != napi_ok ||
        napi_create_promise(env, &work->deferred, &promise) != napi_ok ||
        napi_create_async_work(env, nullptr, name, Execute, Complete, work.get(), &work->async) != napi_ok ||
        napi_queue_async_work(env, work->async) != napi_ok) {
        if (work->async != nullptr) napi_delete_async_work(env, work->async);
        napi_throw_error(env, nullptr, "Unable to schedule media mux");
        return nullptr;
    }
    work.release();
    return promise;
}

napi_value Init(napi_env env, napi_value exports)
{
    napi_property_descriptor properties[] = {{"remux", nullptr, Remux, nullptr, nullptr, nullptr, napi_default, nullptr}};
    napi_define_properties(env, exports, 1, properties);
    return exports;
}

napi_module module = {1, 0, nullptr, Init, "stream_mux", nullptr, {nullptr}};
} // namespace

extern "C" __attribute__((constructor)) void RegisterStreamMux() { napi_module_register(&module); }
