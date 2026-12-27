// Offline VISE ABI smoke test. Run only on our own build in a temporary folder.
// "host" prints the detector's packet. "host files" sends every line it reads to the plugin, the way the
// script does, and prints the answers with "." after each request. "host limbs" gives the plugin a piece of
// memory laid out like the game and checks what it changes there.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <vise.h>
#include <atomic>
#include <cassert>
#include <cstdio>
#include <iostream>
#include <string>
#include <string_view>
#include <thread>

static vise_tick_fn run_tick = nullptr;
static vise_event_fn request = nullptr;
static vise_event_fn wish = nullptr;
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
    const bool limbs = std::string_view(key.data, key.len) == "agiis_euphoria.limbs.v1";
    assert(limbs || std::string_view(key.data, key.len) == "agiis_euphoria.files.v1");
    auto& taken = limbs ? wish : request;
    assert(!taken);
    taken = fn;
    *h = {limbs ? 3u : 2u, 1};
    return VISE_OK;
}
static vise_status_t VISE_CALL unsubscribe(void*, vise_handle_t h) {
    auto& taken = h.id == 3 ? wish : request;
    assert((h.id == 2 || h.id == 3) && taken);
    taken = nullptr;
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

// ---- a little game: our own small function around the 24 bytes the plugin looks for ----------------------------
static constexpr size_t kPlace = 0x33AB0F6, kSize = 184995840;
static constexpr unsigned char kTail[] = {0x3d, 0x10, 0x27, 0x00, 0x00, 0x7f, 0xc7, 0x48, 0x89, 0xf1, 0xe8, 0x4b,
                                          0x2c, 0x3f, 0xfd, 0x34, 0x01, 0x48, 0x83, 0xc4, 0x28, 0x5f, 0x5e, 0xc3};
static unsigned char* image = nullptr;
static vise_target_image_info_v1 game{};
static vise_status_t VISE_CALL target(void*, vise_target_image_info_v1* out) {
    assert(out && out->size == sizeof(*out));
    if (!image) return VISE_ERR_UNAVAILABLE;
    *out = game;
    return VISE_OK;
}
static unsigned char* page() { return image + (kPlace & ~size_t(4095)); }
static void protect(DWORD how) {
    DWORD was;
    assert(VirtualProtect(page(), 4096, how, &was));
}
static DWORD protection() {
    MEMORY_BASIC_INFORMATION info{};
    assert(VirtualQuery(page(), &info, sizeof(info)));
    return info.Protect;
}
static void build(uint32_t stamp = 0x6AF783D4, size_t size = kSize, size_t odd = 0, int jump = 0x7fc7) {
    if (!image) image = static_cast<unsigned char*>(VirtualAlloc(nullptr, kSize, MEM_RESERVE, PAGE_NOACCESS));
    assert(image && VirtualAlloc(page(), 4096, MEM_COMMIT, PAGE_READWRITE));
    auto* called = image + 0x79D000;
    assert(VirtualAlloc(called, 4096, MEM_COMMIT, PAGE_EXECUTE_READWRITE));
    protect(PAGE_READWRITE);
    memset(page(), 0xcc, 4096);
    // may(ms): push rsi; push rdi; sub rsp, 28h; mov eax, ecx; mov rsi, rcx; on to the comparison
    static constexpr unsigned char no[] = {0x31, 0xc0, 0xeb, 0x3f};
    static constexpr unsigned char start[] = {0x56, 0x57, 0x48, 0x83, 0xec, 0x28, 0x89, 0xc8, 0x48, 0x89, 0xce, 0xeb, 0x21};
    static constexpr unsigned char nothing[] = {0x31, 0xc0, 0xc3};
    memcpy(image + 0x33AB0C4, no, sizeof(no));
    memcpy(image + 0x33AB0C8, start, sizeof(start));
    memcpy(image + kPlace, kTail, sizeof(kTail));
    memcpy(called + 0xD50, nothing, sizeof(nothing));
    image[kPlace + 5] = static_cast<unsigned char>(jump >> 8);
    image[kPlace + 6] = static_cast<unsigned char>(jump);
    if (odd) image[kPlace + odd - 1] ^= 1;
    protect(PAGE_EXECUTE_READ);
    FlushInstructionCache(GetCurrentProcess(), page(), 4096);
    game = {sizeof(game), stamp, reinterpret_cast<uintptr_t>(image), size, {"1.0.2.1", 7}};
}
static bool may(int ms) { return reinterpret_cast<bool (*)(int)>(image + 0x33AB0C8)(ms); }
static std::string ask(std::string_view what, double seconds = 0) {
    received.clear();
    wish(nullptr, {"agiis_euphoria.limbs.v1", 23}, {what.data(), what.size()});
    assert(received.empty()); // never inside the event
    run_tick(nullptr, seconds);
    const auto at = received.find("\"limbs\":\"");
    return at == received.npos ? std::string() : received.substr(at + 9, received.find('"', at + 9) - at - 9);
}
static void limbs(HMODULE plugin, vise_plugin_entry_fn init, vise_plugin_shutdown_fn done, vise_host_api_v1& api) {
    static constexpr char on[] = "{\"on\":true}", off[] = "{\"on\":false}";
    unsigned checks = 0;
    const auto check = [&](const char* what, bool ok) {
        if (!ok) std::printf("FAIL  %s (%s)\n", what, received.c_str());
        assert(ok);
        ++checks;
    };
    const auto again = [&] {
        done(&api);
        assert(!run_tick && !wish);
        vise_plugin_info_v1 info{};
        assert(init(&api, &info) == VISE_OK && run_tick && wish);
        run_tick(nullptr, 0);
    };
    unsigned char before[4096];
    const auto same = [&] { return memcmp(before, page(), 4096) == 0; };
    run_tick(nullptr, 0);
    check("It says from the start that it can", received.find("\"limbs\":\"off\"}") != received.npos);
    check("No game there yet", ask(on) == "unknown" && ask(off) == "unknown");
    build();
    memcpy(before, page(), 4096);
    check("The game's own way: 10 seconds", may(0) && may(5000) && may(10000) && !may(10001) && !may(600000));
    again();
    check("Nothing changes before the script asks", same());
    check("On: as long as they lie there", ask(on) == "on" && may(0) && may(10001) && may(600000));
    unsigned changed = 0;
    for (int i = 0; i < 4096; ++i) changed += before[i] != page()[i];
    check("Two bytes, and the memory is locked as before", changed == 2 && protection() == PAGE_EXECUTE_READ);
    check("Asking twice changes nothing", ask(on) == "on" && may(600000));
    check("Off: the game's bytes are back", ask(off) == "off" && same() && !may(10001) && protection() == PAGE_EXECUTE_READ);
    check("Requests without sense do nothing", ask("").empty() && ask("{").empty() && ask("[]").empty() && ask("{\"on\":1}").empty()
          && ask("{\"off\":true}").empty() && ask(std::string(70, ' ') + on).empty() && same());
    check("The state comes with every packet", ask(on) == "on" && ask("{", 2) == "on");
    again();
    check("Stopping the plugin gives it back", same() && ask("{", 2) == "off");
    build(0x6AF783D4, kSize, 0, 0x9090);
    memcpy(before, page(), 4096);
    again();
    check("Another mod did it already: left alone", ask(on) == "other" && ask(off) == "other" && same() && may(600000));
    again();
    check("And never put back by us", same());
    for (const size_t odd : {1, 3, 8, 11, 15, 16, 24}) {
        build(0x6AF783D4, kSize, odd);
        memcpy(before, page(), 4096);
        again();
        check("One byte different: hands off", ask(on) == "unknown" && ask(off) == "unknown" && same());
    }
    build(0x6AF783D4, kSize, 0, 0x7fc8);
    memcpy(before, page(), 4096);
    again();
    check("Another jump: hands off", ask(on) == "unknown" && same());
    build(0x6AF783D5);
    memcpy(before, page(), 4096);
    again();
    check("Another build of the game: hands off", ask(on) == "unknown" && same());
    build(0x6AF783D4, kPlace + 10);
    again();
    check("A game that ends before it: hands off", ask(on) == "unknown" && same());
    build();
    memcpy(before, page(), 4096);
    protect(PAGE_READONLY);
    again();
    check("Memory that isn't code: hands off", ask(on) == "unknown" && same());
    assert(VirtualFree(page(), 4096, MEM_DECOMMIT));
    again();
    check("No memory there: no crash", ask(on) == "unknown");
    build();
    memcpy(before, page(), 4096);
    again();
    // Someone else changes the same spot while ours is in.
    check("On again", ask(on) == "on");
    protect(PAGE_EXECUTE_READWRITE);
    page()[(kPlace & 4095) + 5] = 0x90;
    protect(PAGE_EXECUTE_READ);
    check("Changed by another mod since: left as it is", ask(off) == "other" && may(600000));
    again();
    check("Also at the end", page()[(kPlace & 4095) + 5] == 0x90);
    // The game runs that code on its own threads while the switch goes on and off.
    build();
    again();
    std::atomic<bool> stop{false};
    std::atomic<unsigned> yes{0}, no{0}, wrong{0};
    std::thread threads[4];
    for (auto& t : threads) t = std::thread([&] {
        while (!stop) {
            (may(600000) ? yes : no)++;
            if (!may(5000)) ++wrong;
        }
    });
    for (int i = 0; i < 20000; ++i) assert(ask(i % 2 ? off : on) == (i % 2 ? "off" : "on"));
    stop = true;
    for (auto& t : threads) t.join();
    check("On and off 20,000 times while it runs", wrong == 0 && yes > 0 && no > 0 && same());
    assert(ask(on) == "on");
    done(&api);
    check("Everything is back at the end", same() && !run_tick && !wish && !request);
    assert(FreeLibrary(plugin));
    std::printf("PASS  Bodies can lose limbs any time: %u checks\n", checks);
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
    api.target_image = target;
    vise_plugin_info_v1 info{};
    assert(init(&api, &info) == VISE_ERR_ABI_MISMATCH);
    api.abi_minor = VISE_ABI_MINOR;
    assert(init(&api, &info) == VISE_OK && run_tick && !!request == filesWork && !!wish == filesWork);
    assert(info.size == sizeof(info) && info.abi_major == 1);
    assert(init(&api, &info) == VISE_ERR_ALREADY_REGISTERED);
    if (mode == "limbs") {
        limbs(plugin, init, done, api);
        return 0;
    }
    if (mode == "files") {
        serve();
        done(&api);
        assert(!run_tick && !request && !wish);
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
    assert(!run_tick && !request && !wish);
    assert(FreeLibrary(plugin));
    std::puts(received.c_str());
}
