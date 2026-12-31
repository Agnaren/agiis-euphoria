#pragma once
#include <game_ui.hpp>
#include <cstdio>
#include <mutex>
#include <unordered_map>

namespace pause_settings {
constexpr char state[] = "agiis_euphoria.pause.state.v1";
constexpr char edit[] = "agiis_euphoria.pause.edit.v1";
struct Spec {
    const char *tab, *section, *key, *label, *help;
    uint32_t kind;
    double initial, low, high, step;
    std::vector<const char*> options;
};
const Spec specs[] = {
#include "pause_rows.inc"
};

// The UI callback can run while the script thread is suspended or ticking.
std::mutex pageMutex;

struct Menu {
    vise_gameui_api_v1 ui{};
    vise_handle_t subscription{}, entry{};
    uint32_t page{};
    struct Row { uint32_t id; double value; };
    Row rows[std::size(specs)]{};
    std::optional<double> snapshotValues[std::size(specs)]{};
    bool haveSnapshot = false;
    double retry = 0;
    std::optional<uint32_t> clockSample;
    unsigned unavailableTicks = 0;
    bool watching = false;
    bool collecting = false;
    bool dirty = false;
    std::optional<double> edits[std::size(specs)]{};

    size_t allocated = 0;
    bool cleanupPending = false;
    double cleanupDelay = 0;

    void releasePage(bool shutdown = false) noexcept {
        if (!page) return;
        const auto status = ui.settings_page_destroy(ui.ctx, page);
        if (api->log && (status == VISE_OK || !cleanupPending || shutdown)) {
            char msg[192];
            std::snprintf(msg, sizeof msg, "Agii: settings_page_destroy page=%u rows=%zu status=%d (%s)",
                page, allocated, int(status), status == VISE_OK ? "VISE_OK, released" :
                shutdown ? "failed at shutdown" : "failed, retrying");
            api->log(api->ctx, status == VISE_OK ? VISE_LOG_INFO : VISE_LOG_WARN, view(msg));
        }
        if (status != VISE_OK) {
            cleanupPending = true;
            cleanupDelay = 1.0;
            return;
        }
        cleanupPending = false;
        watching = false;
        allocated = 0;
        for (auto& row : rows) row = {};
        page = 0;
        clockSample.reset();
        unavailableTicks = 0;
    }

    static void VISE_CALL closed(void* user, uint32_t id) noexcept {
        auto& m = *static_cast<Menu*>(user);
        std::lock_guard guard(pageMutex);
        if (!m.watching || m.page != id || m.cleanupPending || m.collecting) return;
        m.collect();
    }

    static int32_t VISE_CALL select(void* user, vise_handle_t) noexcept {
        auto& m = *static_cast<Menu*>(user);
        std::lock_guard guard(pageMutex);
        // Never reopen a partially built or already collected page.
        if (m.cleanupPending || m.collecting) return 1;
        // A second visit before unpausing must preserve the first visit's edits.
        const bool existing = m.page != 0;
        if (!existing && !m.build()) {
            m.releasePage();
            if (api->log) api->log(api->ctx, VISE_LOG_WARN,
                view("Agii: cannot allocate Pause settings, use the Insert overlay"));
        } else if (m.ui.settings_page_open(m.ui.ctx, m.page) != VISE_OK) {
            if (!existing) m.releasePage();
            if (api->log) api->log(api->ctx, VISE_LOG_WARN, view("Agii: cannot open Pause settings"));
        } else {
            m.clockSample.reset();
            m.unavailableTicks = 0;
        }
        return 1;
    }

    static void VISE_CALL receive(void* user, vise_str_view_t, vise_str_view_t payload) noexcept {
        if (!payload.data || payload.len > VISE_EVENT_MAX_PAYLOAD_BYTES) return;
        try {
            files::Value data;
            if (!files::Reader({payload.data, payload.len}).read(data)) return;
            std::unordered_map<std::string, double> values;
            for (const auto& [key, v] : data.items) {
                if (v.kind == files::Value::Kind::number && files::isNumber(v.text))
                    values.emplace(key, std::stod(v.text));
            }
            if (values.empty()) return;
            std::optional<double> next[std::size(specs)]{};
            for (size_t i = 0; i < std::size(specs); ++i) {
                const auto it = values.find(specs[i].key);
                if (it != values.end()) next[i] = it->second;
            }
            auto& m = *static_cast<Menu*>(user);
            std::lock_guard guard(pageMutex);
            std::swap(m.snapshotValues, next);
            m.haveSnapshot = true;
            m.retry = 0;
        } catch (...) {}
    }

    bool bind() {
        using Get = int(VISE_CALL*)(void*, uint32_t);
        auto core = GetModuleHandleW(L"vise_core.dll");
        if (!core) return false;
        auto get = reinterpret_cast<Get>(reinterpret_cast<void*>(GetProcAddress(core,"vise_core_get_gameui_api")));
        return get && get(&ui, sizeof ui) && ui.available && ui.version == VISE_GAMEUI_API_VERSION &&
            ui.size >= offsetof(vise_gameui_api_v1, settings_page_is_open) + sizeof(ui.settings_page_is_open) &&
            ui.settings_page_create && ui.settings_page_destroy && ui.settings_page_tab_add &&
            ui.settings_page_section_add && ui.settings_page_row_add && ui.settings_page_open &&
            ui.settings_page_is_open &&
            ui.settings_page_row_poll;
    }

    bool build() noexcept {
        if (ui.settings_page_create(ui.ctx, files::kMod, &page) != VISE_OK) return false;
        uint32_t tab{}, section{};
        std::string_view lastTab, lastSection;
        for (size_t i = 0; i < std::size(specs); ++i) {
            const auto& s = specs[i];
            if (lastTab != s.tab) {
                if (ui.settings_page_tab_add(ui.ctx, page, s.tab, &tab) != VISE_OK) return false;
                lastTab = s.tab;
                lastSection = {};
            }
            if (lastSection != s.section) {
                if (ui.settings_page_section_add(ui.ctx, tab, s.section, &section) != VISE_OK) return false;
                lastSection = s.section;
            }
            vise_gameui_settings_row_desc_v1 d{};
            d.size = sizeof d;
            d.kind = s.kind;
            d.label = s.label;
            d.help = s.help;
            // A second visit can happen before Luau has received the first edits.
            const double n = edits[i].value_or(snapshotValues[i].value_or(s.initial));
            const double high = s.kind == VISE_SETTINGS_ROW_LIST ? double(s.options.size()-1) : s.high;
            const double current = std::clamp(n, s.low, high);
            d.int_value = int32_t(current);
            d.int_default = int32_t(s.initial);
            d.int_min = int32_t(s.low);
            d.int_max = int32_t(s.high);
            d.int_step = int32_t(s.step);
            d.float_value = float(current);
            d.float_default = float(s.initial);
            d.float_min = float(s.low);
            d.float_max = float(s.high);
            d.float_step = float(s.step);
            d.options = s.options.data();
            d.option_count = uint32_t(s.options.size());
            rows[i].value = s.kind == VISE_SETTINGS_ROW_FLOAT ? double(d.float_value) : double(d.int_value);
            if (ui.settings_page_row_add(ui.ctx, section, &d, &rows[i].id) != VISE_OK) return false;
            ++allocated;
        }
        watching = ui.size >= offsetof(vise_gameui_api_v1, on_settings_page_closed)
                              + sizeof(ui.on_settings_page_closed) &&
            ui.on_settings_page_closed &&
            ui.on_settings_page_closed(ui.ctx, page, closed, this) == VISE_OK;
        if (api->log) api->log(api->ctx, VISE_LOG_INFO, view(watching
            ? "Agii: Pause page registered for immediate release on close"
            : "Agii: Pause close callback unavailable, using resume detection"));
        return true;
    }

    bool registerEntry() {
        vise_pause_entry_desc_v1 desc{};
        desc.size = sizeof desc;
        desc.label = view(files::kMod);
        desc.user = this;
        desc.on_select = select;
        return api->register_pause_entry(api->ctx, &desc, &entry) == VISE_OK;
    }

    bool resumed() {
        // Only check after selection. The page can disappear while Pause is
        // still up, or open and close without a single intervening script tick.
        int32_t open{};
        if (ui.settings_page_is_open(ui.ctx, page, &open) != VISE_OK || open) {
            clockSample.reset();
            unavailableTicks = 0;
            return false;
        }
        vise_native_ctx_v1 timer{};
        timer.size = sizeof timer;
        constexpr uint64_t gameTimer = 0x582C0998B0981713ull; // MISC::GET_GAME_TIMER
        if (!api->invoke_native || api->invoke_native(api->ctx, gameTimer, &timer) != VISE_OK ||
            !timer.return_count) {
            // Hosts without the game clock can only report page closure.
            return ++unavailableTicks >= 3;
        }
        unavailableTicks = 0;
        const auto now = uint32_t(timer.returns[0]);
        if (!clockSample) clockSample = now;
        return now != *clockSample;
    }

    void collect() noexcept {
        collecting = true;
        // Cache successful reads so transient failures only retry missing rows.
        for (size_t i = 0; i < std::size(specs); ++i) {
            auto& row = rows[i];
            if (!row.id) continue;
            const auto& s = specs[i];
            int32_t iv{}, changed{};
            float fv{};
            if (ui.settings_page_row_poll(ui.ctx, row.id, &iv, &fv, &changed) != VISE_OK) return;
            const double actual = s.kind == VISE_SETTINGS_ROW_FLOAT ? double(fv) : double(iv);
            if (actual != row.value) {
                edits[i] = actual;
                dirty = true;
            }
            row.id = 0;
        }
        collecting = false;
        if (api->log) api->log(api->ctx, VISE_LOG_INFO, view("Agii: Pause settings read once"));
        releasePage();
    }

    void tick(double dt) {
        if (!vise_handle_valid(subscription)) return;
        std::unique_lock guard(pageMutex);
        if (!vise_handle_valid(entry)) {
            retry -= dt;
            if (retry > 0) return;
            retry = 5;
            if (!bind()) return;
            if (!haveSnapshot) {
                guard.unlock();
                api->emit_event(api->ctx, view(edit), view("{}"), VISE_EVENT_EMIT_NONE);
                return;
            }
            if (!registerEntry() && api->log)
                api->log(api->ctx, VISE_LOG_WARN, view("Agii: Pause entry unavailable, retrying"));
            return;
        }
        if (cleanupPending) {
            cleanupDelay -= dt;
            if (cleanupDelay <= 0) releasePage();
        } else if (collecting || (page && !watching && resumed())) collect();
        if (!dirty || collecting) return;

        // Serialize and deliver only on the script thread. Merge repeat visits by key.
        std::string outgoing;
        for (size_t i = 0; i < std::size(specs); ++i) {
            if (!edits[i]) continue;
            outgoing += outgoing.empty() ? "{\"" : ",\"";
            outgoing += specs[i].key;
            outgoing += "\":" + std::to_string(*edits[i]);
            snapshotValues[i] = *edits[i];
        }
        outgoing += "}";
        std::optional<double> sent[std::size(specs)]{};
        std::swap(sent, edits);
        dirty = false;
        guard.unlock();
        if (api->emit_event(api->ctx, view(edit), view(outgoing), VISE_EVENT_EMIT_NONE) == VISE_OK) {
            if (api->log) api->log(api->ctx, VISE_LOG_INFO, view("Agii: Pause edits sent " + outgoing));
        } else {
            guard.lock();
            for (size_t i = 0; i < std::size(specs); ++i)
                if (!edits[i]) edits[i] = sent[i];
            dirty = true;
        }
    }

    void start() {
        if (api->abi_minor >= 5 && api->size >= offsetof(vise_host_api_v1, unregister_pause_entry)
            + sizeof(api->unregister_pause_entry) && api->register_pause_entry && api->unregister_pause_entry
            && api->subscribe_event && api->unsubscribe_event)
            api->subscribe_event(api->ctx, view(state), receive, this, &subscription);
    }
    void stop() {
        if (vise_handle_valid(entry)) api->unregister_pause_entry(api->ctx, entry);
        if (vise_handle_valid(subscription)) api->unsubscribe_event(api->ctx, subscription);
        // Unregister drains in-flight callbacks. Never wait for one while holding its mutex.
        uint32_t watched{};
        {
            std::lock_guard guard(pageMutex);
            if (watching) watched = page;
        }
        if (watched) ui.on_settings_page_closed(ui.ctx, watched, nullptr, nullptr);
        std::lock_guard guard(pageMutex);
        releasePage(true);
        *this = {};
    }
};
Menu menu;
}
