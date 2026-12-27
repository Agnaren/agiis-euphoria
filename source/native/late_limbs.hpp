// Agii's Euphoria: bodies can lose limbs for as long as they lie there.
//
// The game stops that 10 seconds after someone dies. No setting and no script call changes it: its code compares
// the time since death with 10,000 ms and jumps away when it's more. While the script asks for it, this takes that
// one jump out of the running game, two bytes in memory, and puts it back afterwards. The game's files are never
// touched.
//
// It knows one build of the game. If that isn't the one that runs, or anything around the jump is different,
// nothing gets changed.
#pragma once
#include <windows.h>
#include <vise.h>
#include <array>
#include <cstdint>
#include <cstring>

namespace limbs {
constexpr char kAsk[] = "agiis_euphoria.limbs.v1";
constexpr uint32_t kBuild = 0x6AF783D4; // 1.0.2.1
constexpr size_t kPlace = 0x33AB0F6;    // the comparison, the jump and the rest of that function
constexpr size_t kJump = 5;             // where the jump is in there
constexpr size_t kWord = 2;             // the 8 bytes that get swapped in one go, on a multiple of 8

using Code = std::array<unsigned char, 24>;
constexpr Code with(unsigned char a, unsigned char b) {
    return {0x3d, 0x10, 0x27, 0x00, 0x00, a, b, 0x48, 0x89, 0xf1, 0xe8, 0x4b,
            0x2c, 0x3f, 0xfd, 0x34, 0x01, 0x48, 0x83, 0xc4, 0x28, 0x5f, 0x5e, 0xc3};
}
constexpr Code kGame = with(0x7f, 0xc7);  // jump if greater
constexpr Code kOurs = with(0x66, 0x90);  // one instruction that does nothing: no thread can stand halfway in it
constexpr Code kOther = with(0x90, 0x90); // the way other mods do it
static_assert((kPlace + kWord) % 8 == 0 && kJump >= kWord && kJump + 2 <= kWord + 8);

class Limit {
public:
    // Asks for it one way or the other, and says how it is now:
    //   "off"      the game's own 10 seconds      "on"       no limit
    //   "other"    another mod took it out        "unknown"  not the game we know, nothing changed
    //   "refused"  Windows didn't allow it
    const char* set(const vise_host_api_v1& api, bool anyTime) noexcept {
        if (!code_) code_ = find(api);
        if (!code_) return "unknown";
        if (!anyTime) giveBack();
        else if (is(kGame)) ours_ = swap(kGame, kOurs);
        if (is(kGame)) return anyTime ? "refused" : "off";
        if (is(kOurs) && ours_) return "on";
        return is(kOurs) || is(kOther) ? "other" : "unknown";
    }

    void giveBack() noexcept {
        if (ours_ && is(kOurs)) ours_ = !swap(kOurs, kGame);
    }

private:
    unsigned char* code_ = nullptr;
    bool ours_ = false;

    bool is(const Code& code) const noexcept { return std::memcmp(code_, code.data(), code.size()) == 0; }

    static unsigned char* find(const vise_host_api_v1& api) noexcept {
        vise_target_image_info_v1 game{};
        game.size = sizeof(game);
        if (!api.target_image || api.target_image(api.ctx, &game) != VISE_OK || game.coff_timestamp != kBuild
            || !game.base_address || game.base_address % 4096 != 0 || game.image_size < kPlace + kGame.size()) return nullptr;
        auto* code = reinterpret_cast<unsigned char*>(static_cast<uintptr_t>(game.base_address)) + kPlace;
        MEMORY_BASIC_INFORMATION page{};
        constexpr DWORD runs = PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY;
        if (!VirtualQuery(code, &page, sizeof(page)) || page.State != MEM_COMMIT || !(page.Protect & runs)
            || (page.Protect & PAGE_GUARD)) return nullptr;
        const auto* end = static_cast<unsigned char*>(page.BaseAddress) + page.RegionSize;
        return code + kGame.size() <= end ? code : nullptr;
    }

    bool swap(const Code& from, const Code& to) noexcept {
        LONG64 before, after;
        std::memcpy(&before, from.data() + kWord, sizeof(before));
        std::memcpy(&after, to.data() + kWord, sizeof(after));
        auto* word = reinterpret_cast<volatile LONG64*>(code_ + kWord);
        DWORD was = 0;
        if (!VirtualProtect(code_ + kWord, sizeof(before), PAGE_EXECUTE_READWRITE, &was)) return false;
        // All eight bytes at once: the game runs the old code or the new, never half of it.
        const bool done = InterlockedCompareExchange64(word, after, before) == before;
        VirtualProtect(code_ + kWord, sizeof(before), was, &was);
        FlushInstructionCache(GetCurrentProcess(), code_ + kWord, sizeof(before));
        return done;
    }
};
} // namespace limbs
