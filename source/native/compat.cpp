// Agii's Euphoria. VISE 1.3+ plugin without game natives or hooks. It does three things for the script:
// it says whether Fight Club is installed and where its rings are (never loading or calling that mod),
// it keeps the settings and saves as files (settings_files.hpp), and it lifts the game's 10-second limit
// on cutting up bodies while the script asks for that (late_limbs.hpp).
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <vise.h>
#include <filesystem>
#include <string>
#include <string_view>
#include "settings_files.hpp"
#include "late_limbs.hpp"

namespace {
namespace fs = std::filesystem;
constexpr char kEvent[] = "agiis_euphoria.detector.v1";
constexpr wchar_t kFightClub[] = L"fight_club.dll";
constexpr char kVersion[] = "7.8.1";
constexpr size_t kEventLimit = 16384;

const vise_host_api_v1* api = nullptr;
vise_handle_t token{};
vise_handle_t requests{};
vise_handle_t wishes{};
files::Shelf shelf;
limbs::Limit limbLimit;
const char* limbState = "off";
int limbWish = -1; // what the script asked for last, -1 when that's done
std::string snapshot;
double elapsed = 2;
bool loaded = false;
bool warned = false;
bool keepsFiles = false;
bool cutsLimbs = false;

vise_str_view_t view(std::string_view s) noexcept { return {s.data(), s.size()}; }

fs::path modsFolder() {
    // If the runner embeds VISE, the executable is the fallback.
    std::wstring name(32768, L'\0');
    const auto n = GetModuleFileNameW(GetModuleHandleW(L"vise_core.dll"),
                                     name.data(), static_cast<DWORD>(name.size()));
    if (!n || n >= name.size()) return {};
    name.resize(n);
    return fs::path(name).parent_path() / L"mods";
}

// Forward only venue coordinates and the four ring corners. Never send
// comments, prop data, filenames or user settings over the public event bus.
std::string coordinates(const fs::path& file) {
    const auto data = files::readFile(file);
    if (!data) return {};
    std::string rows;
    std::string_view rest(*data);
    if (rest.substr(0, 3) == "\xef\xbb\xbf") rest.remove_prefix(3);
    while (!rest.empty()) {
        const auto end = rest.find('\n');
        auto line = rest.substr(0, end);
        rest.remove_prefix(end == rest.npos ? rest.size() : end + 1);
        const auto start = line.find_first_not_of(" \t");
        if (start == line.npos) continue;
        line.remove_prefix(start);
        if (line.back() == '\r') line.remove_suffix(1);
        if (line.empty() || line.front() == '#' || line.size() > 512) continue;
        const bool corners = line.substr(0, 6) == "@ring|";
        if (!corners && line.front() == '@') continue;
        size_t fields = 1;
        const size_t limit = corners ? 6 : 5;
        for (size_t j = 0; j < line.size(); ++j) {
            if (line[j] != '|') continue;
            if (fields == limit) { line = line.substr(0, j); break; }
            ++fields;
        }
        if (fields != limit || rows.size() + line.size() + 2 > kEventLimit) continue;
        for (const unsigned char c : line) {
            // Keep the payload JSON-safe, even for a malformed or non-UTF8 file.
            rows += (c >= 32 && c <= 126 && c != '"' && c != '\\') ? static_cast<char>(c) : ' ';
        }
        rows += "\\n";
    }
    return rows;
}

std::string scan(bool inProcess) {
    const auto mods = modsFolder();
    if (mods.empty()) return {};
    const DWORD attr = GetFileAttributesW((mods / kFightClub).c_str());
    const auto error = GetLastError();
    // An access error is inconclusive. Keep the script's default safeguards.
    if (!inProcess && attr == INVALID_FILE_ATTRIBUTES &&
        error != ERROR_FILE_NOT_FOUND && error != ERROR_PATH_NOT_FOUND) return {};
    const bool present = inProcess || (attr != INVALID_FILE_ATTRIBUTES && !(attr & FILE_ATTRIBUTE_DIRECTORY));
    if (!present) return "{\"installed\":false,\"loaded\":false,\"venues\":\"\"";
    const auto path = mods / L"FightClub" / L"venues.txt";
    return std::string("{\"installed\":true,\"loaded\":") + (inProcess ? "true" : "false")
        + ",\"venues\":\"" + coordinates(path) + '"';
}

// What was found, and what this plugin can do for the script.
std::string packet() {
    std::string all = snapshot;
    if (keepsFiles) all += ",\"files\":true";
    if (cutsLimbs) all += std::string(",\"limbs\":\"") + limbState + '"';
    return all + '}';
}

void VISE_CALL onRequest(void*, vise_str_view_t, vise_str_view_t payload) noexcept {
    try {
        if (payload.data && payload.len <= VISE_EVENT_MAX_PAYLOAD_BYTES) shelf.ask({payload.data, payload.len});
    } catch (...) {
        // Out of memory. The script sends everything again at the next start.
    }
}

void VISE_CALL onWish(void*, vise_str_view_t, vise_str_view_t payload) noexcept {
    try {
        files::Value ask;
        if (!payload.data || payload.len > 64 || !files::Reader({payload.data, payload.len}).read(ask)) return;
        const auto* on = ask.get("on");
        if (on && on->kind == files::Value::Kind::flag) limbWish = on->on ? 1 : 0;
    } catch (...) {
        // Out of memory. The script asks again after the next packet.
    }
}

void serveFiles() {
    if (!shelf.busy()) return;
    const auto mods = modsFolder();
    if (mods.empty()) return;
    const auto answer = shelf.step(mods);
    if (!answer.empty()) api->emit_event(api->ctx, view(files::kAnswer), view(answer), VISE_EVENT_EMIT_NONE);
}

void VISE_CALL tick(void*, double dt) noexcept {
    if (!api) return;
    try {
        serveFiles();
    } catch (...) {
        // A file we can't handle must never unwind into the VISE host.
    }
    elapsed += dt;
    if (limbWish >= 0) {
        limbState = limbLimit.set(*api, limbWish == 1);
        limbWish = -1;
        elapsed = 2; // say so right away
    }
    if (elapsed < 2.0) return;
    elapsed = 0;
    try {
        // Native mods are installed before launch. Re-check for late loader
        // startup and replay the cached discovery for hot-reloaded Luau scripts.
        const bool inProcess = GetModuleHandleW(kFightClub) != nullptr;
        if (snapshot.empty() || inProcess != loaded) {
            snapshot = scan(inProcess);
            loaded = inProcess;
        }
        if (!snapshot.empty() &&
            api->emit_event(api->ctx, view(kEvent), view(packet()), VISE_EVENT_EMIT_NONE) == VISE_OK) return;
    } catch (...) {
        // A failed read must never unwind into the VISE host.
    }
    if (!warned && api->log) {
        warned = true;
        api->log(api->ctx, VISE_LOG_WARN, view("Agii: detector unavailable, default ring protection remains active"));
    }
}
} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info) {
    // Only the public ABI through emit_event (1.3) is required.
    if (!host || host->size < offsetof(vise_host_api_v1, emit_event) + sizeof(host->emit_event)
        || host->abi_major != 1 || host->abi_minor < 3) return VISE_ERR_ABI_MISMATCH;
    if (!info || !host->register_tick || !host->unregister_tick || !host->emit_event)
        return VISE_ERR_INVALID_ARG;
    if (api) return VISE_ERR_ALREADY_REGISTERED;
    *info = {sizeof(*info), 1, 3, view("Agii's Euphoria compatibility"), view(kVersion), view("Agnar")};
    elapsed = 2;
    snapshot.clear();
    warned = false;
    shelf = {};
    limbLimit = {};
    limbState = "off";
    limbWish = -1;
    const auto result = host->register_tick(host->ctx, tick, nullptr, &token);
    if (result != VISE_OK) return result;
    api = host;
    // Without this the mod still works, only the files are missing.
    const bool listens = host->subscribe_event && host->unsubscribe_event;
    keepsFiles = listens && host->subscribe_event(host->ctx, view(files::kAsk), onRequest, nullptr, &requests) == VISE_OK;
    cutsLimbs = listens && host->subscribe_event(host->ctx, view(limbs::kAsk), onWish, nullptr, &wishes) == VISE_OK;
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host) {
    if (api && host == api) {
        if (vise_handle_valid(token)) host->unregister_tick(host->ctx, token);
        if (keepsFiles) host->unsubscribe_event(host->ctx, requests);
        if (cutsLimbs) host->unsubscribe_event(host->ctx, wishes);
        limbLimit.giveBack();
    }
    api = nullptr;
    token = requests = wishes = {};
    keepsFiles = cutsLimbs = false;
    shelf = {};
    snapshot.clear();
}
