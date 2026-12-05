// Baker for Godot inside a game's own GDExtension.
//
// A game with C++ of its own that uses Baker links the runtime (the CMake target
// baker_godot::runtime) into its extension rather than shipping this one beside it: two
// extensions that each link Baker put two Bakers in the process, each with its own symbol
// table and tweaks, and a value the dock changes in one is not the value the game's C++
// reads in the other. Linked once, the game's C++ and the `Baker` autoload share one.
//
//   void initialize(godot::ModuleInitializationLevel level) {
//       baker_godot::register_types(level);   // BakerRuntime, BakerBinding
//       if (level == godot::MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(MyGame);
//   }
//
// The project then keeps addons/baker's scripts and leaves out its baker.gdextension.
#pragma once

#include <baker/config.hpp>
#include <godot_cpp/godot.hpp>

namespace baker_godot {

// Registers the classes the addon's scripts extend. Call from the extension's initializer,
// at every level: it acts at the scene level and ignores the others.
void register_types(godot::ModuleInitializationLevel level);

// The `Baker` autoload's Config: the project's layer stack, as the dock and every binding
// see it. Null before the autoload enters the tree and after it leaves. Main thread only;
// read it at a frame's start or in a node's callback, never across a reload.
[[nodiscard]] baker::Config* config() noexcept;

}  // namespace baker_godot
