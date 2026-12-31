// Agii's Euphoria. VISE 1.3+ plugin without hooks. It registers the Pause settings page,
// says whether Fight Club is installed and where its rings are (never loading or calling that mod),
// and it keeps the settings and saves as files (settings_files.hpp).
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <vise.h>
#include <filesystem>
#include <string>
#include <string_view>
#include "settings_files.hpp"

namespace {
namespace fs = std::filesystem;
constexpr char kEvent[] = "agiis_euphoria.detector.v1";
constexpr wchar_t kFightClub[] = L"fight_club.dll";
constexpr char kVersion[] = "7.6.4";
constexpr size_t kEventLimit = 16384;

const vise_host_api_v1* api = nullptr;
vise_handle_t token{};
vise_handle_t requests{};
files::Shelf shelf;
std::string snapshot;
double elapsed = 2;
bool loaded = false;
bool warned = false;
bool keepsFiles = false;

vise_str_view_t view(std::string_view s) noexcept { return {s.data(), s.size()}; }

}

#include "pause_settings.hpp"

namespace {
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
    const std::string end = keepsFiles ? "\",\"files\":true}" : "\"}";
    if (!present) return "{\"installed\":false,\"loaded\":false,\"venues\":\"" + end;
    const auto path = mods / L"FightClub" / L"venues.txt";
    return std::string("{\"installed\":true,\"loaded\":") + (inProcess ? "true" : "false")
        + ",\"venues\":\"" + coordinates(path) + end;
}

void VISE_CALL onRequest(void*, vise_str_view_t, vise_str_view_t payload) noexcept {
    try {
        if (payload.data && payload.len <= VISE_EVENT_MAX_PAYLOAD_BYTES) shelf.ask({payload.data, payload.len});
    } catch (...) {
        // Out of memory. The script sends everything again at the next start.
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
        pause_settings::menu.tick(dt);
    } catch (...) {
        // A file we can't handle must never unwind into the VISE host.
    }
    elapsed += dt;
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
            api->emit_event(api->ctx, view(kEvent), view(snapshot), VISE_EVENT_EMIT_NONE) == VISE_OK) return;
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
    const auto result = host->register_tick(host->ctx, tick, nullptr, &token);
    if (result != VISE_OK) return result;
    api = host;
    pause_settings::menu.start();
    // Without this the mod still works, only the files are missing.
    keepsFiles = host->subscribe_event && host->unsubscribe_event
        && host->subscribe_event(host->ctx, view(files::kAsk), onRequest, nullptr, &requests) == VISE_OK;
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host) {
    if (api && host == api) {
        if (vise_handle_valid(token)) host->unregister_tick(host->ctx, token);
        pause_settings::menu.stop();
        if (keepsFiles) host->unsubscribe_event(host->ctx, requests);
    }
    api = nullptr;
    token = requests = {};
    keepsFiles = false;
    shelf = {};
    snapshot.clear();
}
