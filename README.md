# Godot Export Pipeline

<p align="center"><img src="icon.svg" alt="Export Pipeline icon" width="128"></p>

[English](README.md) | [简体中文](README.zh-CN.md)

This is a Godot export tool I use internally. I have used it in several public and private projects; see the examples below. AI did a substantial amount of work on this plugin.

To some extent, this plugin addresses [this proposal](https://github.com/godotengine/godot-proposals/issues/11331).

What it does:

- For the PCK: analyze which project files are actually reachable at runtime, then skip the rest during export.
- For the export template: find the engine classes and modules the project actually uses, generate a build profile, and print the SCons command for compiling a smaller template.

The two parts are independent. You can reduce the PCK size without compiling a Godot export template yourself.

For most games, a trimmed export template can be smaller than 30 MB. This refers to the template itself, not the PCK.

How much PCK pruning helps depends on the project. If you planned ahead and every asset in the project is actually used, it will make very little difference (although it can still remove development-only plugins and other files that should not ship). If you like keeping various assets and experiments in the project, PCK pruning can be very useful.

The plugin only works during analysis and export. It does not rewrite scenes, resources, or scripts in your project. It writes export configuration, reports, and logs under `res://tools/`. If an exported project does not run or has missing resources after following the steps below, please file an [issue](https://github.com/univeous/godot_export_pipeline/issues).

Only GDScript projects are supported at the moment. I have not implemented C# source dependency analysis or tested this on a C# project, so I do not know what will happen.

Development and testing use Godot 4.7.

## Install and get started

Download the repository, copy `addons/export_pipeline/` to the same location in your project, then enable **Export Pipeline** under **Project > Project Settings > Plugins**.

<details>
<summary><strong>Pruning the PCK</strong></summary>

Export as usual, with the preset's resource filter set to **Export all resources**. The plugin runs its analysis during export and leaves unreachable files out of the final PCK.

- If the project does not load resources through paths assembled at runtime, this is usually all you need.
- If it does, the analyzer reports `load()` / `ResourceLoader.load()` calls it cannot resolve. Add the relevant file or directory to `dynamic_load_whitelist` in `tools/export_analyzer.json`, then analyze again. (This is not really ideal: every resource on the whitelist is exported even if it is not actually used. I have another plugin that handles this problem better, but it is not ready to be made public yet.)
- To disable pruning for one preset, add `no_prune` to its custom features.
- Skipping a file keeps it out of the PCK, but Godot builds the exported UID cache and global class list from the preset's file set before export plugins run, so every skipped file (with **Export all resources**, every file in the project) is still listed there by path. If those file names should not ship, run `godot --headless --path . -s addons/export_pipeline/set_preset_exclusions.gd -- "<preset>" [release|debug]` before a command-line export. It writes the same skip list into the preset as an exclusion list, so Godot leaves the files out itself. It edits `export_presets.cfg`: back the file up first and restore it after the export, as with `set_preset_template.gd`.
- Run **Project > Tools > Run Export Analysis** to analyze manually. The HTML report opens automatically and explains what is kept, what is skipped, and why.

The first run creates `tools/export_analyzer.json`. I recommend committing this configuration. The generated HTML/Markdown/JSON reports and prune log usually do not need to be committed.

`res://tools/` is still hard-coded and cannot be changed in Project Settings. This is not ideal, but I do not have the time to change it right now; contributions are very welcome.

</details>

<details>
<summary><strong>Trimming the export template</strong></summary>

You need a working Godot build environment before using this part. The plugin does not install Python, SCons, a compiler, or platform SDKs. Start with the [official Godot compilation documentation](https://docs.godotengine.org/en/stable/contributing/development/compiling/index.html).

Run **Project > Tools > Generate Build Profile**. The menu runs the analyzer first; on a fresh install this also creates the default configuration and report before generating the build profile and printing the SCons command.

Or run it from the command line:

```sh
godot --headless --path . -s addons/export_pipeline/analyzer/export_analyzer.gd
godot --headless --path . -s addons/export_pipeline/build_profile_gen.gd
```

This writes `tools/engine.build` and prints a SCons command for the host OS: Windows, macOS, and Linux/BSD map to `windows`, `macos`, and `linuxbsd`. For a cross-build, set `build_platform` and (if needed) `build_arch` in `tools/export_analyzer.json`. Other accepted platforms are `web`, `android`, and `ios`. The target toolchain is still your responsibility; follow that platform's Godot build guide.

The printed command also turns off engine parts the project cannot reach, derived from project settings rather than assumed: the Vulkan/D3D12 backends when the renderer is Compatibility, minizip without ZIP readers, and, on Godot 4.8 or newer, the RenderingDevice renderer the project does not use (`forward_plus_renderer=no`, `forward_mobile_renderer=no`, or `rendering_device=no` for Compatibility-only projects; see godotengine/godot#103100). Those renderer options are only emitted when the running editor is 4.8+, because older SCons builds reject them.

After compiling, select the resulting executable as the custom template in the Godot export preset. The build profile can change as the project changes, so regenerate and rebuild it before a final release. With the SCons cache intact, this normally does not mean recompiling everything.

</details>

<details>
<summary><strong>Examples</strong></summary>

[Purge Protocol](https://etheremia.itch.io/purge-protocol) was made for a game jam. We put many experimental 3D models into the project while trying ideas, then left a lot of them unused. Export Pipeline reduced the Windows build from about 2 GB to 91 MB.

This is an unusually strong case. A project that plans its asset layout and cleans up throughout development will normally see a smaller improvement. The use of a custom trimmed engine template also affects the final number.

I also use the plugin in an unreleased commercial project.

</details>

## Details

<details>
<summary><strong>How reachability is decided</strong></summary>

Analysis starts from the main scene, autoloads, resource paths in `project.godot` (including settings whose engine default already names a file, such as `audio/buses/default_bus_layout` → `res://default_bus_layout.tres`, which Godot never writes to `project.godot` while it stays at the default), and any roots added in the configuration. It then follows:

- `ext_resource` and resource paths in scenes, resources, and shaders;
- literal `preload()`, `load()`, and `extends` paths in GDScript, plus `class_name` and engine-class references;
- ResourceLoader dependencies of binary `.res` / `.scn` files;
- paths and global classes in configurable text formats such as `.dialogue`;
- `.import` and remap data for imported assets;
- asset-registry members and TileSet sources handled by built-in extensions.

A directory mentioned in code is not expanded automatically. The analyzer cannot know which file will be selected from it at runtime, so it warns instead. Add the directory to the whitelist when all or part of it must ship.

</details>

### Configuration

Configuration lives in `tools/export_analyzer.json`. The commonly used keys are:

| Key | Purpose |
|---|---|
| `extra_roots` | Additional files or directories used as analysis roots |
| `dynamic_load_whitelist` | Files/directories loaded by name or computed path at runtime |
| `editor_only` | Path prefixes that must never ship in a runtime export |
| `ignored_settings` | `project.godot` settings that should not become roots |
| `ignored_autoloads` | Autoload names that should not ship |
| `text_scan_extensions` | Content-file extensions to scan as text |
| `extensions` | Analyzer/export extension scripts |
| `tileset_tree_shake_dirs` | Provided by the built-in `tileset_tree_shake` extension: TileSet directories whose unused sources may be removed |
| `tileset_tree_shake_keep` | Provided by the built-in `tileset_tree_shake` extension: TileSet sources used by runtime code and kept explicitly |
| `prune_on_export` | Enable PCK pruning during export |
| `prune_refresh_analysis` | Re-run analysis before every export |
| `build_text_server` | Use the `adv` or smaller `fb` text server in a custom template |
| `build_platform` | SCons target platform; `auto` follows the host OS |
| `build_arch` | Target architecture; `auto` follows the running Godot editor |
| `build_extra_modules` | Godot modules to add manually to a custom template |
| `build_exclude_modules` | Godot modules to exclude manually |

<details>
<summary><strong>What happens during export</strong></summary>

By default the plugin analyzes again before every export, then:

- skips unreachable files, `editor_only` paths, `res://tools/`, and itself;
- removes editor-only autoloads from the in-memory exported ProjectSettings without changing `project.godot` on disk;
- removes unused sources from exported TileSets through an extension;
- disables unused TileMap navigation in exported scenes when navigation has already been compiled out of the custom build profile;
- writes `tools/export_prune_log.json` for inspection;
- reports how many skipped files are still listed in the exported UID cache and class list, and reports an error when the preset's exclusion list drops a file the analysis marks as used (for example a `set_preset_exclusions.gd` list that was never restored).

</details>

<details>
<summary><strong>How the custom export template is derived</strong></summary>

`build_profile_gen.gd` combines engine classes found in the report, types stored inside used resources, engine identifiers in GDScript, objects in project settings, and the closure of API return/property types. It writes the result to `tools/engine.build`. A script's identifiers are read from its code only, as `BuildProfileLint` reads them: a class named in a comment or a string (`is_class("TextEdit")`, a theme type, a log line) is not a use of it; a class made by its name, `ClassDB.instantiate("TabBar")`, is. `build_profile_gen.gd`'s static `classes_named(code)` gives that list for a source.

3D, navigation, physics, advanced GUI, texture transcoders, and the text server are kept from positive evidence. If the project uses reflection, runtime class names, or another entry point the analyzer cannot see, add the required module through `build_extra_modules`.

Always test a custom template. Export the PCK, run it with the new template, and check stderr. A profile can become stale after the project gains new content or features. The export plugin catches some known conflicts, but that check is not a replacement for a smoke test.

To catch the drift before an export, call `BuildProfileLint.left_out_uses(["res://game"], BuildProfileLint.PROFILE_PATH, {}, BuildProfileLint.unshipped())` from a test: it reads the scripts the export ships and lists every use of a class the profile leaves out (in `disabled_classes`, or compiled out by a `disable_*` option), as `path:line uses Class (why)`. `unshipped()` runs the analyzer again, as an export does, and returns what the export leaves out (nothing reaches it, or it is editor-only): such a script never meets the trimmed engine, so it is skipped. When a finding is a class the code now needs, regenerate the profile and rebuild the template. The plugin's own checks run with `godot --headless --path . -s tests/run.gd`.

</details>

<details>
<summary><strong>Extensions</strong></summary>

Projects with special resource rules can add scripts to `extensions`. An extension can take over dependency extraction for a file type, add reachable files, explain why a file is unused, customize resources and scenes during export, and read configuration keys of its own. For example, `tileset_tree_shake_dirs` and `tileset_tree_shake_keep` belong to the built-in `tileset_tree_shake` extension. The interfaces and built-in examples live in `addons/export_pipeline/analyzer/ext/`.

</details>

### Font subsets (optional)

A CJK face is 10–20 MB; the characters a game shows are a small part of it. `addons/export_pipeline/fonts/` cuts a face down to them, plus the common sets a later text or a content pack is likely to need. It does nothing unless the project has `res://tools/font_subset.json`:

```json
{
  "fonts": [{"source": "fonts_source/MyFace.ttf", "out": "fonts/MyFace.subset.ttf"}],
  "roots": ["game", "i18n"],
  "keep": ["ascii", "cjk_punct", "kana", "gb2312_1"],
  "meta_out": "fonts/MyFace.subset.json"
}
```

Run `godot --headless --path . -s addons/export_pipeline/fonts/font_subset_run.gd` (needs `hb-subset` or `uv`), or add `-- --check` to only check. Characters come from translation CSVs (every column but the key and a `?context` column), `.dialogue` files, and the string literals of scripts and scenes (comments are never shown). Named sets: `ascii`, `latin_ext`, `punct`, `cjk_punct`, `kana`, `gb2312_1` (3755 common hanzi), `jis_1` (2965 common kanji). Optional keys: `skip`, `types`, `chars`, `chars_out`, `source_chars_out`, `meta` (copied into the provenance). A test can call `FontSubset.missing()`: it lists characters the game shows that a subset lacks, and skips when the project has no config or no subset has been made on this machine. Keep full faces in a `.gdignore` folder so Godot does not import and export them.

## License

[MIT](LICENSE), Copyright © 2026 univeous.
