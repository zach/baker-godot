// What a game's own extension calls (include/baker_godot/embed.hpp).

#include "baker_godot/embed.hpp"

#include "baker_binding.hpp"
#include "baker_runtime.hpp"

#include <godot_cpp/core/class_db.hpp>

namespace baker_godot {

void register_types(godot::ModuleInitializationLevel level) {
    if (level != godot::MODULE_INITIALIZATION_LEVEL_SCENE) return;
    GDREGISTER_CLASS(BakerRuntime);
    GDREGISTER_CLASS(BakerBinding);
}

baker::Config* config() noexcept {
    BakerRuntime* runtime = BakerRuntime::get_singleton();
    return runtime ? runtime->config() : nullptr;
}

}  // namespace baker_godot
