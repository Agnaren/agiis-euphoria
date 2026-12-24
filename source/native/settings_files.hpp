// Agii's Euphoria: the settings and saves as files, easy to keep and to send to someone.
//
//   mods\AgiisEuphoria\settings.json       always a copy of the settings as they are now
//   mods\AgiisEuphoria\Saves\<name>.json   one file for every save in the menu
//   mods\AgiisEuphoria\Saves\Deleted\      where a file goes when its save is deleted in the menu
//
// The script asks for this over VISE's event bus and checks every setting it gets back. This side
// only reads and writes text files inside that one folder. Nothing in there is ever loaded or run.
#pragma once
#include <windows.h>
#include <algorithm>
#include <charconv>
#include <cmath>
#include <deque>
#include <filesystem>
#include <fstream>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace files {
namespace fs = std::filesystem;
constexpr char kAsk[] = "agiis_euphoria.files.v1";
constexpr char kAnswer[] = "agiis_euphoria.files.answer.v1";
constexpr char kMod[] = "Agii's Euphoria";
constexpr size_t kFileLimit = 65536; // bytes in one file
constexpr size_t kTextLimit = 20000; // the settings of one save, "name=value;name=value"
constexpr size_t kPiece = 4000;      // VISE takes at most 4 KB in one text of an event
constexpr size_t kFiles = 40;        // files looked at in the Saves folder
constexpr size_t kWaiting = 64;      // requests that can wait for their turn

// ---- JSON: just enough for our own files, and safe with anything else -------------------------
struct Value {
    enum class Kind { none, flag, number, text, list, object };
    Kind kind = Kind::none;
    bool on = false;
    std::string text;                                 // a text, or a number as it was written
    std::vector<std::pair<std::string, Value>> items; // of an object, or of a list (without names)

    const Value* get(std::string_view name) const {
        for (const auto& item : items) if (item.first == name) return &item.second;
        return nullptr;
    }
    std::string_view str(std::string_view name) const {
        const Value* v = get(name);
        return v && v->kind == Kind::text ? std::string_view(v->text) : std::string_view();
    }
};

bool isNumber(std::string_view s) {
    double v = 0;
    const auto end = s.data() + s.size();
    const auto [stop, error] = std::from_chars(s.data(), end, v);
    return !s.empty() && s.size() <= 32 && error == std::errc() && stop == end && std::isfinite(v);
}

class Reader {
public:
    explicit Reader(std::string_view text) : rest_(text) {
        if (rest_.substr(0, 3) == "\xef\xbb\xbf") rest_.remove_prefix(3);
    }
    bool read(Value& out) {
        if (!value(out, 0)) return false;
        space();
        return rest_.empty();
    }

private:
    std::string_view rest_;
    size_t values_ = 0;

    void space() {
        const auto n = rest_.find_first_not_of(" \t\r\n");
        rest_.remove_prefix(n == rest_.npos ? rest_.size() : n);
    }
    bool take(char c) {
        space();
        if (rest_.empty() || rest_.front() != c) return false;
        rest_.remove_prefix(1);
        return true;
    }
    bool word(std::string_view w) {
        if (rest_.substr(0, w.size()) != w) return false;
        rest_.remove_prefix(w.size());
        return true;
    }
    bool value(Value& out, int depth) {
        space();
        if (rest_.empty() || depth > 6 || ++values_ > 2000) return false;
        switch (rest_.front()) {
        case '{': return group(out, depth, Value::Kind::object, '}');
        case '[': return group(out, depth, Value::Kind::list, ']');
        case '"': out.kind = Value::Kind::text; return text(out.text);
        case 't': out.kind = Value::Kind::flag; out.on = true; return word("true");
        case 'f': out.kind = Value::Kind::flag; return word("false");
        case 'n': return word("null");
        default: break;
        }
        const auto n = std::min(rest_.find_first_not_of("+-.0123456789eE"), rest_.size());
        out.kind = Value::Kind::number;
        out.text = rest_.substr(0, n);
        rest_.remove_prefix(n);
        return isNumber(out.text);
    }
    bool group(Value& out, int depth, Value::Kind kind, char end) {
        out.kind = kind;
        rest_.remove_prefix(1);
        while (!take(end)) { // a comma too many is fine: people change these files by hand
            std::pair<std::string, Value> item;
            if (kind == Value::Kind::object) {
                space();
                if (rest_.empty() || rest_.front() != '"' || !text(item.first) || !take(':')) return false;
            }
            if (!value(item.second, depth + 1)) return false;
            out.items.push_back(std::move(item));
            if (!take(',')) return take(end);
        }
        return true;
    }
    bool text(std::string& out) {
        rest_.remove_prefix(1);
        while (!rest_.empty()) {
            const char c = rest_.front();
            rest_.remove_prefix(1);
            if (c == '"') return true;
            if (static_cast<unsigned char>(c) < 32) return false;
            if (c != '\\') { out += c; continue; }
            if (rest_.empty()) return false;
            const char kind = rest_.front();
            rest_.remove_prefix(1);
            if (kind == 'u') {
                unsigned code = 0;
                const auto hex = rest_.substr(0, 4);
                const auto [stop, error] = std::from_chars(hex.data(), hex.data() + hex.size(), code, 16);
                if (hex.size() < 4 || error != std::errc() || stop != hex.data() + 4) return false;
                rest_.remove_prefix(4);
                out += code >= 32 && code < 127 ? static_cast<char>(code) : '?'; // our own texts are plain
            } else if (kind == '"' || kind == '\\' || kind == '/') {
                out += kind;
            } else if (std::string_view("bfnrt").find(kind) != std::string_view::npos) {
                out += ' ';
            } else {
                return false;
            }
        }
        return false;
    }
};

std::string inQuotes(std::string_view s) {
    std::string out = "\"";
    for (const char c : s) {
        if (c == '"' || c == '\\') out += '\\';
        out += static_cast<unsigned char>(c) < 32 ? ' ' : c;
    }
    return out + '"';
}

// ---- settings: the script's "name=value;name=value" and the file people see -------------------
bool isSetting(std::string_view name) {
    if (name.empty() || name.size() > 40) return false;
    return std::all_of(name.begin(), name.end(), [](char c) {
        return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_';
    });
}

// The settings in one of our files, or nothing if it isn't one. The .ragdoll files of the old
// Share-Settings tool hold the script's text as it is.
std::string settingsIn(const Value& file) {
    const Value* settings = file.get("settings");
    if (file.str("mod") != kMod || !settings) return {};
    std::string out;
    if (settings->kind == Value::Kind::text) {
        out = settings->text;
        const bool plain = std::all_of(out.begin(), out.end(), [](char c) { return c > 32 && c < 127 && c != '"' && c != '\\'; });
        if (!plain) return {};
    }
    for (const auto& [name, value] : settings->items) {
        const bool flag = value.kind == Value::Kind::flag;
        if (!isSetting(name) || (!flag && value.kind != Value::Kind::number)) continue;
        if (!out.empty()) out += ';';
        out += name + '=' + (flag ? (value.on ? "true" : "false") : value.text);
    }
    return out.size() <= kTextLimit ? out : std::string();
}

std::string document(std::string_view version, std::string_view name, std::string_view text) {
    const std::string line = "\r\n  ";
    std::string out = "{" + line + "\"mod\": " + inQuotes(kMod) + "," + line + "\"format\": 2," + line
        + "\"version\": " + inQuotes(version) + ",";
    if (!name.empty()) out += line + "\"name\": " + inQuotes(name) + ",";
    out += line + "\"about\": " + inQuotes(name.empty()
        ? "A copy of the settings as they are now. The mod writes it again after every change. To use someone's settings, put their file in the Saves folder."
        : "One save of the mod. To use it, put this file in mods/AgiisEuphoria/Saves and load it in the menu: Save tab.")
        + "," + line + "\"settings\": {";
    const char* gap = "";
    while (!text.empty()) {
        const auto end = std::min(text.find(';'), text.size());
        const auto pair = text.substr(0, end);
        text.remove_prefix(std::min(end + 1, text.size()));
        const auto is = pair.find('=');
        if (is == pair.npos) continue;
        const auto key = pair.substr(0, is), value = pair.substr(is + 1);
        if (!isSetting(key) || !(value == "true" || value == "false" || isNumber(value))) continue;
        out += gap + line + "  " + inQuotes(key) + ": " + std::string(value);
        gap = ",";
    }
    return out + line + "}\r\n}\r\n";
}

// ---- files --------------------------------------------------------------------------------------
std::optional<std::string> readFile(const fs::path& file) {
    std::ifstream in(file, std::ios::binary | std::ios::ate);
    if (!in) return std::nullopt;
    const std::streamoff size = in.tellg();
    if (size < 0 || size > static_cast<std::streamoff>(kFileLimit)) return std::nullopt;
    std::string data(static_cast<size_t>(size), '\0');
    if (size > 0 && !in.seekg(0).read(data.data(), size)) return std::nullopt;
    return data;
}

bool isFile(const fs::path& file) {
    const DWORD kind = GetFileAttributesW(file.c_str());
    return kind != INVALID_FILE_ATTRIBUTES && !(kind & FILE_ATTRIBUTE_DIRECTORY);
}

bool move(const fs::path& from, const fs::path& to) {
    return MoveFileExW(from.c_str(), to.c_str(), MOVEFILE_REPLACE_EXISTING) != 0;
}

bool folder(const fs::path& dir) {
    std::error_code error;
    fs::create_directories(dir, error);
    return fs::is_directory(dir, error);
}

// Written next to the old one first, so a crash never leaves half a file. A file that says the same
// already is left alone. One we can't read (a slip while changing it by hand) is kept as .broken.
bool writeFile(const fs::path& file, const std::string& data) {
    if (isFile(file)) {
        const auto old = readFile(file);
        if (old == data) return true;
        Value json;
        if (!old || !Reader(*old).read(json) || settingsIn(json).empty()) move(file, fs::path(file) += L".broken");
    }
    const fs::path fresh = fs::path(file) += L".new";
    {
        std::ofstream out(fresh, std::ios::binary | std::ios::trunc);
        out.write(data.data(), static_cast<std::streamsize>(data.size()));
        out.close();
        if (out && move(fresh, file)) return true;
    }
    DeleteFileW(fresh.c_str());
    return false;
}

// A save's name as a file name. What Windows doesn't allow becomes "_", with a short code behind it
// so two names never end up in one file.
std::wstring fileName(std::string_view name) {
    std::string safe;
    unsigned code = 2166136261u;
    for (const char c : name) {
        const bool ok = c >= 32 && c < 127 && std::string_view("<>:\"/\\|?*").find(c) == std::string_view::npos;
        safe += ok ? c : '_';
        code = (code ^ static_cast<unsigned char>(c)) * 16777619u;
    }
    if (!safe.empty() && (safe.back() == '.' || safe.back() == ' ')) safe.back() = '_';
    std::string first = safe.substr(0, safe.find('.'));
    std::transform(first.begin(), first.end(), first.begin(), [](char c) { return c >= 'a' && c <= 'z' ? static_cast<char>(c - 32) : c; });
    const bool port = first.size() == 4 && (first.substr(0, 3) == "COM" || first.substr(0, 3) == "LPT");
    if (port || first == "CON" || first == "PRN" || first == "AUX" || first == "NUL") safe = '_' + safe;
    if (safe != name) safe += " ~" + std::to_string(code % 10000);
    return std::wstring(safe.begin(), safe.end());
}

// Someone who renames a file expects that name in the menu. The name inside counts as long as the
// file still carries it.
std::string saveName(const fs::path& file, const Value& json) {
    const auto stem = file.stem().wstring();
    const std::string inside(json.str("name"));
    if (!inside.empty() && fileName(inside) == stem) return inside;
    std::string name;
    for (const wchar_t c : stem) if (c >= 32 && c < 127) name += static_cast<char>(c);
    return name.empty() ? inside : name;
}

// ---- what the script asks for ---------------------------------------------------------------------
// Everything runs on VISE's script thread. An event only gets in line; every tick then does one small
// thing, so a full Saves folder never holds up a frame.
class Shelf {
public:
    void ask(std::string_view request) {
        if (asked_.size() < kWaiting) asked_.emplace_back(request);
    }
    bool busy() const { return !asked_.empty() || !answers_.empty() || next_ < found_.size(); }

    // One answer to send, or nothing.
    std::string step(const fs::path& mods) {
        if (answers_.empty()) {
            if (next_ < found_.size()) {
                readNext();
            } else if (!asked_.empty()) {
                const std::string request = std::move(asked_.front());
                asked_.pop_front();
                handle(mods / L"AgiisEuphoria", request);
            }
        }
        if (answers_.empty()) return {};
        std::string answer = std::move(answers_.front());
        answers_.pop_front();
        return answer;
    }

private:
    std::deque<std::string> asked_, answers_;
    std::vector<fs::path> found_; // of the last look; the script names them by their number
    size_t next_ = 0;

    void tell(std::string_view op, size_t id, std::string_view name, std::string_view text) {
        std::string out = "{\"op\":" + inQuotes(op) + ",\"id\":" + std::to_string(id) + ",\"name\":" + inQuotes(name) + ",\"cfg\":[";
        for (size_t i = 0; i < text.size(); i += kPiece) out += (i ? "," : "") + inQuotes(text.substr(i, kPiece));
        answers_.push_back(out + "]}");
    }

    void look(const fs::path& saves) {
        found_.clear();
        next_ = 0;
        std::error_code error;
        for (fs::directory_iterator it(saves, error), end; !error && it != end; it.increment(error)) {
            const auto& file = it->path();
            const auto type = file.extension().wstring();
            const bool old = _wcsicmp(type.c_str(), L".ragdoll") == 0;
            if (!old && _wcsicmp(type.c_str(), L".json") != 0) continue;
            // An old .ragdoll next to its .json was taken over before.
            if (!isFile(file) || (old && isFile(fs::path(file).replace_extension(L".json")))) continue;
            if (found_.size() < kFiles) found_.push_back(file);
        }
        std::sort(found_.begin(), found_.end());
        if (found_.empty()) tell("looked", 0, "", "");
    }

    void readNext() {
        const size_t id = next_++;
        const auto data = readFile(found_[id]);
        Value json;
        const bool read = data && Reader(*data).read(json);
        tell("file", id + 1, saveName(found_[id], json), read ? settingsIn(json) : std::string());
        if (next_ == found_.size()) tell("looked", next_, "", "");
    }

    void handle(const fs::path& root, const std::string& request) {
        Value ask;
        if (!Reader(request).read(ask)) return;
        const auto op = ask.str("op");
        const auto saves = root / L"Saves";
        if (op == "look") return look(saves);
        if (op == "restore") {
            const auto data = readFile(root / L"settings.json");
            Value json;
            return tell("settings", 0, "", data && Reader(*data).read(json) ? settingsIn(json) : std::string());
        }
        const std::string name(ask.str("name"));
        std::string text;
        if (const Value* cfg = ask.get("cfg")) for (const auto& piece : cfg->items) text += piece.second.text;
        bool ok = false;
        if (op == "settings") {
            ok = folder(root) && writeFile(root / L"settings.json", document(ask.str("version"), "", text));
        } else if (op == "save" && !name.empty()) {
            const auto file = saves / (fileName(name) + L".json");
            ok = folder(saves);
            // A file put here by hand takes over the name the script gave its save.
            const Value* id = ask.get("id");
            size_t from = 0;
            if (id && id->kind == Value::Kind::number) std::from_chars(id->text.data(), id->text.data() + id->text.size(), from);
            if (ok && from > 0 && from <= found_.size() && found_[from - 1] != file) move(found_[from - 1], file);
            ok = ok && writeFile(file, document(ask.str("version"), name, text));
        } else if (op == "delete" && !name.empty()) {
            ok = true;
            for (const wchar_t* type : {L".json", L".ragdoll"}) {
                const auto file = saves / (fileName(name) + type);
                if (isFile(file)) ok = folder(saves / L"Deleted") && move(file, saves / L"Deleted" / file.filename()) && ok;
            }
        } else {
            return;
        }
        answers_.push_back(std::string("{\"op\":\"wrote\",\"ok\":") + (ok ? "true" : "false") + ",\"name\":" + inQuotes(name) + "}");
    }
};
} // namespace files
