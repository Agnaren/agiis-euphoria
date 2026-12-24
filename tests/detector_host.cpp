// Offline VISE ABI smoke test. Run only on our own build in a temporary folder.
// "host" prints the detector's packet. "host files" sends every line it reads to the plugin, the way the
// script does, and prints the answers with "." after each request.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <vise.h>
#include <cassert>
#include <cstdio>
#include <iostream>
#include <string>
#include <string_view>

static vise_tick_fn run_tick = nullptr;
static vise_event_fn request = nullptr;
static std::string received;
static std::string answer;
static unsigned count = 0;
static bool filesWork = true;

static vise_status_t VISE_CALL start(void*, vise_tick_fn fn, void*, vise_handle_t* h) {
    run_tick = fn;
    *h = {1, 1};
    return VISE_OK;
}
static vise_status_t VISE_CALL stop(void*, vise_handle_t h) {
    assert(h.id == 1 && run_tick);
    run_tick = nullptr;
    return VISE_OK;
}
static vise_status_t VISE_CALL subscribe(void*, vise_str_view_t key, vise_event_fn fn, void*, vise_handle_t* h) {
    if (!filesWork) return VISE_ERR_NOT_SUPPORTED;
    assert(std::string_view(key.data, key.len) == "agiis_euphoria.files.v1" && !request);
    request = fn;
    *h = {2, 1};
    return VISE_OK;
}
static vise_status_t VISE_CALL unsubscribe(void*, vise_handle_t h) {
    assert(h.id == 2 && request);
    request = nullptr;
    return VISE_OK;
}
static vise_status_t VISE_CALL emit(void*, vise_str_view_t key, vise_str_view_t data, uint32_t) {
    assert(data.len < VISE_EVENT_MAX_PAYLOAD_BYTES);
    if (std::string_view(key.data, key.len) == "agiis_euphoria.files.answer.v1") {
        assert(answer.empty()); // one a tick at most
        answer.assign(data.data, data.len);
        return VISE_OK;
    }
    assert(std::string_view(key.data, key.len) == "agiis_euphoria.detector.v1");
    received.assign(data.data, data.len);
    ++count;
    return VISE_OK;
}
static void serve() {
    std::string line;
    while (std::getline(std::cin, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        request(nullptr, {"agiis_euphoria.files.v1", 23}, {line.data(), line.size()});
        assert(answer.empty()); // never inside the event
        for (int quiet = 0; quiet < 3;) {
            answer.clear();
            run_tick(nullptr, 0);
            if (answer.empty()) { ++quiet; continue; }
            quiet = 0;
            std::puts(answer.c_str());
        }
        std::puts(".");
        std::fflush(stdout);
    }
}
int main(int argc, char** argv) {
    const std::string_view mode = argc > 1 ? argv[1] : "";
    filesWork = mode != "nofiles";
    HMODULE plugin = LoadLibraryW(L".\\plugins\\AgiisCompatibility.asi");
    if (!plugin) return 11;
    // Win32 exposes an untyped FARPROC, so copy it to the matching SDK type.
    vise_plugin_entry_fn init{};
    vise_plugin_shutdown_fn done{};
    auto f = GetProcAddress(plugin, "vise_plugin_init");
    auto g = GetProcAddress(plugin, "vise_plugin_shutdown");
    static_assert(sizeof(init) == sizeof(f) && sizeof(done) == sizeof(g));
    memcpy(&init, &f, sizeof(f));
    memcpy(&done, &g, sizeof(g));
    assert(init && done);
    vise_host_api_v1 api{};
    api.size = sizeof(api);
    api.abi_major = 1;
    api.abi_minor = 2;
    api.register_tick = start;
    api.unregister_tick = stop;
    api.emit_event = emit;
    api.subscribe_event = subscribe;
    api.unsubscribe_event = unsubscribe;
    vise_plugin_info_v1 info{};
    assert(init(&api, &info) == VISE_ERR_ABI_MISMATCH);
    api.abi_minor = VISE_ABI_MINOR;
    assert(init(&api, &info) == VISE_OK && run_tick && !!request == filesWork);
    assert(info.size == sizeof(info) && info.abi_major == 1);
    assert(init(&api, &info) == VISE_ERR_ALREADY_REGISTERED);
    if (mode == "files") {
        serve();
        done(&api);
        assert(!run_tick && !request);
        return FreeLibrary(plugin) ? 0 : 12;
    }
    run_tick(nullptr, 0);
    assert(count == 1 && !received.empty());
    const auto first = received;
    run_tick(nullptr, 1);
    assert(count == 1);
    run_tick(nullptr, 1);
    assert(count == 2 && received == first);
    assert(GetModuleHandleW(L"fight_club.dll") == nullptr);
    done(&api);
    assert(!run_tick && !request);
    assert(FreeLibrary(plugin));
    std::puts(received.c_str());
}
