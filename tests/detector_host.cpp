// Offline VISE ABI smoke test. Run only on our own build in a temporary folder.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <vise.h>
#include <cassert>
#include <cstdio>
#include <string>
#include <string_view>

static vise_tick_fn run_tick = nullptr;
static std::string received;
static unsigned count = 0;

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
static vise_status_t VISE_CALL emit(void*, vise_str_view_t key, vise_str_view_t data, uint32_t) {
    assert(std::string_view(key.data, key.len) == "agiis_euphoria.detector.v1");
    assert(data.len < VISE_EVENT_MAX_PAYLOAD_BYTES);
    received.assign(data.data, data.len);
    ++count;
    return VISE_OK;
}
int main() {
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
    vise_plugin_info_v1 info{};
    assert(init(&api, &info) == VISE_ERR_ABI_MISMATCH);
    api.abi_minor = VISE_ABI_MINOR;
    assert(init(&api, &info) == VISE_OK && run_tick);
    assert(info.size == sizeof(info) && info.abi_major == 1);
    assert(init(&api, &info) == VISE_ERR_ALREADY_REGISTERED);
    run_tick(nullptr, 0);
    assert(count == 1 && !received.empty());
    const auto first = received;
    run_tick(nullptr, 1);
    assert(count == 1);
    run_tick(nullptr, 1);
    assert(count == 2 && received == first);
    assert(GetModuleHandleW(L"fight_club.dll") == nullptr);
    done(&api);
    assert(!run_tick);
    assert(FreeLibrary(plugin));
    std::puts(received.c_str());
}
