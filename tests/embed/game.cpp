// A game's extension, for tests/embed.sh: Baker for Godot's classes registered from its
// own entry point, and a class of its own whose C++ reads the project's data through
// Baker's headers, from the Config the `Baker` autoload opened.

#include "baker_godot/embed.hpp"

#include <baker/config.hpp>
#include <baker/symbol.hpp>

#include <gdextension_interface.h>
#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/string.hpp>

#include <string>

namespace {

class GameProbe : public godot::Node {
    GDCLASS(GameProbe, godot::Node)

public:
    // Whether the game's C++ sees the autoload's Config at all.
    bool has_config() const { return baker_godot::config() != nullptr; }

    // A number read by the game's C++, straight from the Config: `fallback` if the data
    // lacks the path.
    double read(const godot::String& path, double fallback) const {
        const baker::Config* config = baker_godot::config();
        if (!config) return fallback;
        const godot::CharString utf8 = path.utf8();
        auto value = config->get<double>(baker::Path(std::string(utf8.get_data())), fallback);
        return value ? *value : fallback;
    }

    // The Config's epoch, which every change to the data advances: the game's C++ and the
    // autoload see one count.
    int64_t epoch() const {
        const baker::Config* config = baker_godot::config();
        return config ? static_cast<int64_t>(config->epoch()) : -1;
    }

protected:
    static void _bind_methods() {
        godot::ClassDB::bind_method(godot::D_METHOD("has_config"), &GameProbe::has_config);
        godot::ClassDB::bind_method(godot::D_METHOD("read", "path", "fallback"), &GameProbe::read);
        godot::ClassDB::bind_method(godot::D_METHOD("epoch"), &GameProbe::epoch);
    }
};

void initialize(godot::ModuleInitializationLevel level) {
    baker_godot::register_types(level);
    if (level == godot::MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(GameProbe);
}

void uninitialize(godot::ModuleInitializationLevel) {}

}  // namespace

extern "C" {
GDExtensionBool GDE_EXPORT embed_game_init(GDExtensionInterfaceGetProcAddress get_proc_address,
                                           GDExtensionClassLibraryPtr library,
                                           GDExtensionInitialization* initialization) {
    godot::GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
    init.register_initializer(initialize);
    init.register_terminator(uninitialize);
    init.set_minimum_library_initialization_level(godot::MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
}
