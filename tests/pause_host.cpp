#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <vise.h>
#include <cassert>
#include "../source/native/settings_files.hpp"

vise_host_api_v1 host{};
auto api = &host;
vise_str_view_t view(std::string_view s) { return {s.data(), s.size()}; }
#include "../source/native/pause_settings.hpp"

static vise_pause_entry_desc_v1 entry{};
static uint32_t tabs{}, sections{}, rows{};
static bool opened{}, destroyed{}, emitted{};
static uint32_t polls{}, checks{}, clockMs{}, capacity = 512;

static double values[513]{};
static bool edited{};
static uint32_t failures{}, attempts{}, warnings{}, releases{}, passes{}, batches{};
static vise_gameui_settings_page_closed_fn closeFn{};
static void* closeUser{};
static bool rejectWatch{}, unregistered{};
static uint32_t failRow{};

int main() {
    using namespace pause_settings;
    host.log = [](void*, vise_log_level_t level, vise_str_view_t data) {
        std::string_view line(data.data, data.len);
        if (line == "Agii: Pause settings read once") ++passes;
        if (line.find("settings_page_destroy") == line.npos) return;
        if (level == VISE_LOG_INFO) {
            assert(destroyed && line.find("status=0 (VISE_OK, released)") != line.npos);
            ++releases;
        } else {
            assert(level == VISE_LOG_WARN && line.find("status=7") != line.npos);
            ++warnings;
        }
    };
    host.register_pause_entry = [](void*, const vise_pause_entry_desc_v1* d, vise_handle_t* h) {
        assert(std::string_view(d->label.data,d->label.len) == files::kMod);
        entry = *d;
        *h = {1,1};
        return VISE_OK;
    };
    host.unregister_pause_entry = [](void*, vise_handle_t) { entry = {}; return VISE_OK; };
    host.unsubscribe_event = [](void*, vise_handle_t) { return VISE_OK; };
    host.emit_event = [](void*, vise_str_view_t key, vise_str_view_t data, uint32_t) {
        assert(std::string_view(key.data,key.len) == edit);
        assert(std::string_view(data.data,data.len) == "{\"enabled\":1.000000}");
        ++batches;
        emitted = true;
        return VISE_OK;
    };
    host.invoke_native = [](void*, uint64_t hash, vise_native_ctx_v1* call) {
        assert(hash == 0x582C0998B0981713ull);
        call->return_count = 1;
        call->returns[0] = clockMs;
        return VISE_OK;
    };
    menu.subscription = {2,1};
    auto& u = menu.ui;
    u.settings_page_create = [](void*, const char*, uint32_t* id) { tabs = sections = rows = 0; destroyed = false; *id = 3; return VISE_OK; };
    u.settings_page_destroy = [](void*, uint32_t id) {
        assert(id == 3 && !destroyed);
        ++attempts;
        if (failures) { --failures; return VISE_ERR_UNAVAILABLE; }
        destroyed = true;
        closeFn = nullptr;
        closeUser = nullptr;
        return VISE_OK;
    };
    u.settings_page_tab_add = [](void*, uint32_t, const char*, uint32_t* id) { *id = ++tabs; return VISE_OK; };
    u.settings_page_section_add = [](void*, uint32_t, const char*, uint32_t* id) { *id = ++sections; return VISE_OK; };
    u.settings_page_row_add = [](void*, uint32_t, const vise_gameui_settings_row_desc_v1* d, uint32_t* id) {
        assert(d->label && *d->label && d->kind <= VISE_SETTINGS_ROW_LIST);
        if (d->kind == VISE_SETTINGS_ROW_LIST) assert(d->option_count && d->options);
        if (rows == capacity) return VISE_ERR_OUT_OF_MEMORY;
        *id = ++rows;
        values[*id] = d->kind == VISE_SETTINGS_ROW_FLOAT ? double(d->float_value) : double(d->int_value);
        return VISE_OK;
    };
    u.settings_page_open = [](void*, uint32_t id) { opened = id == 3; return VISE_OK; };
    u.settings_page_is_open = [](void*, uint32_t, int32_t* open) { ++checks; *open = opened; return VISE_OK; };
    u.settings_page_row_poll = [](void*, uint32_t id, int32_t* v, float* f, int32_t* changed) {
        if (failRow == id) { failRow = 0; return VISE_ERR_UNAVAILABLE; }
        ++polls;
        *v = int32_t(values[id]);
        *f = float(values[id]);
        *changed = id == 1 && edited;
        if (id == 1) edited = false;
        return VISE_OK;
    };
    Menu::receive(&menu, {}, view("{\"enabled\":0}"));
    assert(menu.registerEntry());
    auto idle = [] { for (int i = 0; i < 1000; ++i) menu.tick(0.03); };
    idle();
    assert(!checks && !polls && !rows && !menu.page);

    // Pool exhaustion must release even a partially built page.
    capacity = 12;
    failures = 1;
    entry.on_select(entry.user, menu.entry);
    assert(menu.cleanupPending && menu.page == 3 && menu.allocated == 12 && !releases);
    menu.tick(1.1);
    assert(!polls && !passes && releases == 1 && warnings == 1);
    assert(destroyed && !menu.page && !opened);
    capacity = 512;
    assert(entry.on_select(entry.user, menu.entry) && opened);
    assert(tabs == 8 && sections <= 128 && rows > 200 && rows <= 512 && values[1] == 0);
    values[1] = 1;
    edited = true;
    idle();
    assert(!polls && !destroyed);
    opened = false;
    idle(); // still paused on the parent menu, game timer frozen
    assert(!polls && !destroyed);
    assert(entry.on_select(entry.user, menu.entry) && opened && values[1] == 1);
    // No script ticks at all inside the second visit.
    opened = false;
    menu.tick(0.03);
    ++clockMs;
    menu.tick(0.03);
    assert(emitted && destroyed && !menu.page && polls == rows);
    emitted = false;
    const auto previous = checks;
    idle();
    assert(!emitted && checks == previous && polls == rows);

    // Reopen with an updated snapshot and exit without editing.
    Menu::receive(&menu, {}, view("{\"enabled\":0}"));
    assert(entry.on_select(entry.user, menu.entry) && values[1] == 0);
    opened = false;
    menu.tick(0.03);
    ++clockMs;
    menu.tick(0.03);
    assert(!emitted && destroyed && polls == 2*rows);

    // Read the backing values even if the SDK missed its changed flag.
    assert(entry.on_select(entry.user, menu.entry));
    values[1] = 1;
    opened = false;
    menu.tick(0.03);
    ++clockMs;
    menu.tick(0.03);
    assert(emitted && destroyed && polls == 3*rows);
    // Two failed destroy attempts must not block delivery, repeat a pass or report success.
    Menu::receive(&menu, {}, view("{\"enabled\":0}"));
    assert(entry.on_select(entry.user, menu.entry));
    values[1] = 1;
    opened = false;
    failures = 2;
    const auto prior = attempts;
    menu.tick(0.03);
    ++clockMs;
    menu.tick(0.03);
    assert(menu.cleanupPending && menu.page == 3 && !destroyed && batches == 3);
    assert(releases == 4 && warnings == 2 && passes == 4);
    entry.on_select(entry.user, menu.entry);
    assert(!opened);
    menu.tick(0.5);
    assert(attempts == prior + 1);
    menu.tick(0.6);
    assert(!destroyed && attempts == prior + 2 && warnings == 2 && releases == 4);
    menu.tick(1.1);
    assert(destroyed && !menu.page && !menu.cleanupPending && releases == 5);
    idle();
    assert(attempts == prior + 3 && polls == 4*rows && batches == 3 && passes == 4);
    u.on_settings_page_closed = [](void*, uint32_t id, vise_gameui_settings_page_closed_fn fn, void* user) {
        assert(id == 3 && !destroyed);
        if (rejectWatch) return VISE_ERR_NOT_SUPPORTED;
        if (!fn) unregistered = true;
        closeFn = fn;
        closeUser = user;
        return VISE_OK;
    };
    // A non-null tail outside the advertised ABI must never be called.
    u.size = offsetof(vise_gameui_api_v1, on_settings_page_closed);
    assert(entry.on_select(entry.user, menu.entry) && !closeFn && !menu.watching);
    opened = false;
    menu.tick(0.03);
    ++clockMs;
    menu.tick(0.03);
    assert(destroyed);
    u.size = sizeof u;
    rejectWatch = true;
    assert(entry.on_select(entry.user, menu.entry) && !closeFn && !menu.watching);
    opened = false;
    menu.tick(0.03);
    ++clockMs;
    menu.tick(0.03);
    assert(destroyed);
    rejectWatch = false;
    const auto priorChecks = checks, priorPolls = polls;
    auto back = [] {
        assert(opened && closeFn);
        opened = false;
        closeFn(closeUser, 3);
    };
    Menu::receive(&menu, {}, view("{\"enabled\":0}"));
    assert(entry.on_select(entry.user, menu.entry) && closeFn && menu.watching);
    idle();
    assert(checks == priorChecks && polls == priorPolls);
    closeFn(closeUser, 99);
    assert(!destroyed && polls == priorPolls);
    values[1] = 1;
    back();
    assert(destroyed && !menu.page && !closeFn && polls == priorPolls + rows && batches == 3);
    // No script ticks between visits. Reopen with pending edits and close unchanged.
    assert(entry.on_select(entry.user, menu.entry) && values[1] == 1);
    back();
    assert(destroyed && batches == 3 && polls == priorPolls + 2*rows);
    idle();
    assert(batches == 4 && checks == priorChecks && polls == priorPolls + 2*rows);
    assert(entry.on_select(entry.user, menu.entry) && values[1] == 1);
    failRow = 12;
    failures = 1;
    back();
    assert(menu.collecting && !destroyed);
    menu.tick(0.03);
    assert(menu.cleanupPending && polls == priorPolls + 3*rows);
    menu.tick(1.1);
    assert(destroyed && polls == priorPolls + 3*rows && batches == 4);
    assert(entry.on_select(entry.user, menu.entry) && opened && closeFn);
    menu.stop();
    assert(!entry.on_select && destroyed && unregistered && !closeFn);
    puts("PASS  Immediate release on Back, reopen without ticks, deferred edits, retries and old SDK fallback");
    puts("PASS  Destroy status, partial cleanup, retry without duplicate polls or edits, shutdown");
    printf("PASS  Pause menu lazy allocation, no idle polls, one read per row on resume, release (%u settings)\n",rows);
}
