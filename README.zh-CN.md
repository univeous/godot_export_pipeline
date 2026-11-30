# Godot Export Pipeline

<p align="center"><img src="icon.svg" alt="Export Pipeline icon" width="128"></p>

[简体中文](README.zh-CN.md) | [English](README.md)

这是一个我在内部使用的 Godot 导出工具；我在多个公开和未公开的项目里用过它，案例见下文。AI 在这个插件的开发中做了很多工作。

这某种程度上解决了[这个proposal](https://github.com/godotengine/godot-proposals/issues/11331)

它做的：

- 对 PCK：分析项目里哪些文件在运行时真的可达，导出时跳过其余资源
- 对导出模板：找出项目实际使用的引擎类和模块，生成 build profile，并给出编译较小导出模板的 SCons 命令

两部分互相独立，只想缩减 PCK 体积，不想自己编译 Godot 导出模板也可以正常使用。

对于大多数游戏，裁剪后的导出模板可以小于 30 MB；这里只指导出模板本身，不包括 PCK。

PCK 修剪的效果见仁见智。如果您提前规划好了，项目里的所有资源都用得上，那它几乎没什么用（不过仍然可以帮您剔除用不到的开发期插件和其他不该进入成品的文件）；但如果您喜欢在项目里放各种东西来实验，PCK 修剪会很有用。

插件只在分析和导出阶段工作。它不会改写项目中的场景、资源或脚本；它会在`res://tools/` 下写导出配置、报告和日志。如果您按照下面的步骤操作后，导出的项目仍然无法运行或出现缺失资源，请提交issue。

目前只支持 GDScript 项目。我没有实现 C# 源码依赖分析，也没有在 C# 项目里验证过它，所以我不知道会怎么样。开发和测试版本是 Godot 4.7。

## 安装和快速上手

下载仓库，把 `addons/export_pipeline/` 放到项目的同名目录，然后在**项目 > 项目设置 > 插件** 中启用 **Export Pipeline**。

<details>
<summary><strong>裁剪 PCK</strong></summary>

像以前一样导出，只需把导出预设的资源过滤设为**导出所有资源**。插件会在导出时运行分析，并从最终 PCK 中跳过不可达文件。

- 如果项目没有通过拼接字符串等方式动态加载资源，通常到这里就够了。
- 如果有，分析器会把无法判断的 `load()` / `ResourceLoader.load()` 写进警告和报告。把对应文件或目录加入`tools/export_analyzer.json` 的 `dynamic_load_whitelist`，重新分析即可。（这个方法其实并不是特别理想；白名单中的所有资源都会被导出，即使没有被实际用到；我有另外的一个插件可以较好地解决这个问题，不过我还没有准备好公开它）
- 如果某个导出预设不想裁剪，在它的 custom features 中加入 `no_prune`。
- 跳过的文件不会进 PCK，但 Godot 在导出插件运行之前就按预设的文件集合生成了导出包里的 UID 缓存和全局类列表，所以被跳过的文件（选**导出所有资源**时就是整个项目的文件）仍然以路径的形式留在那里。不想让这些文件名进包的话，命令行导出前先运行 `godot --headless --path . -s addons/export_pipeline/set_preset_exclusions.gd -- "<预设名>" [release|debug]`。它把同一份跳过清单写进预设的排除列表，由 Godot 自己把这些文件排除掉。它会改 `export_presets.cfg`：请先备份，导出后还原（和 `set_preset_template.gd` 一样）。
- 可以从 **项目 > 工具 > Run Export Analysis** 手动分析。分析完成后会自动打开html报告，里面会说明哪些文件保留、哪些文件跳过，以及判断依据。

第一次运行会自动创建 `tools/export_analyzer.json`。这个配置建议提交到版本控制；HTML/Markdown/JSON 报告和 prune log 通常不用提交。

`res://tools/` 目前还是固定路径，不能从项目设置里修改。这不太理想，但我暂时没有精力改；很欢迎您的贡献。

</details>

<details>
<summary><strong>裁剪导出模板</strong></summary>

这一部分需要您事先配好 Godot 的编译环境。插件不会帮您安装 Python、SCons、编译器或平台 SDK。请先看[Godot 官方编译文档](https://docs.godotengine.org/zh-cn/stable/contributing/development/compiling/index.html)。

从 **项目 > 工具 > Generate Build Profile** 运行。菜单会先自动分析项目；首次运行时也会一并创建默认配置和报告，然后再生成 build profile、打印 SCons命令。

或者从命令行运行：

```sh
godot --headless --path . -s addons/export_pipeline/analyzer/export_analyzer.gd
godot --headless --path . -s addons/export_pipeline/build_profile_gen.gd
```

它会写出 `tools/engine.build`，并按本机 OS 打印 SCons 命令：Windows、macOS、Linux/BSD 分别对应 `windows`、`macos`、`linuxbsd`。需要交叉编译时，在 `tools/export_analyzer.json` 里设置 `build_platform`，必要时再设置`build_arch`。另外也接受 `web`、`android` 和 `ios`。目标平台的工具链仍需您自己准备，并按对应平台的官方编译文档配置。

打印的命令还会关掉项目用不到的引擎部分，依据是项目设置而不是猜测：渲染器为 Compatibility 时关掉 Vulkan/D3D12 后端，没有 ZIP 读取器时关掉 minizip；在 Godot 4.8 及更新版本上，还会关掉项目不用的那个 RenderingDevice 渲染器（`forward_plus_renderer=no`、`forward_mobile_renderer=no`，纯 Compatibility 项目则是 `rendering_device=no`，见 godotengine/godot#103100）。这几个渲染器选项只在当前编辑器为 4.8+ 时输出，因为更老的 SCons 构建不认识它们。

编译完成后，在 Godot 的导出预设里把生成的可执行文件设为 custom template。build profile 会随着项目内容变化。正式发布前最好重新生成并重新编译一次；如果 SCons 缓存还在，通常不会重新编译全部文件。

</details>

<details>
<summary><strong>案例</strong></summary>

[Purge Protocol](https://etheremia.itch.io/purge-protocol) 是一个 game jam作品。开发时为了试验方案，我们往项目里放了很多最后没有用到的 3D 模型。使用这个插件后，Windows 成品从约 2 GB 缩小到 91 MB。

这是一个比较极端的例子。如果您从一开始就规划目录并持续清理资产，改善一般不会这么大；使用的是不是自定义裁剪模板也会影响最终数字。

我还在一个未公开的商业项目里使用这个插件。

</details>

## 细节

<details>
<summary><strong>它怎么判断文件是否可达</strong></summary>

分析从主场景、autoload、`project.godot` 中的资源路径（含引擎默认值本身就指向文件的设置，如 `audio/buses/default_bus_layout` → `res://default_bus_layout.tres`——保持默认时 Godot 不会把它写进 `project.godot`），以及您手动配置的根开始，然后继续追踪：

- 场景、资源和 shader 中的 `ext_resource` 与资源路径；
- GDScript 中字面量形式的 `preload()`、`load()`、`extends`、`class_name` 和引擎类引用；
- 二进制 `.res` / `.scn` 的 ResourceLoader 依赖；
- `.dialogue` 等可配置文本格式里的路径和全局类；
- 导入资源的 `.import` / remap 关系；
- 内置扩展识别的 asset registry 成员和 TileSet source。

目录不会因为在脚本中出现就自动展开。分析器不知道运行时究竟会从目录里取什么，所以只会报警；要保留整个目录，请明确加入白名单。

</details>

### 配置

配置文件是 `tools/export_analyzer.json`。常用项目如下：

| 项目 | 用途 |
|---|---|
| `extra_roots` | 额外作为分析起点的文件或目录 |
| `dynamic_load_whitelist` | 运行时通过名字或拼接路径加载的文件/目录 |
| `editor_only` | 永远不进入运行时导出的路径前缀 |
| `ignored_settings` | 不应成为分析起点的 `project.godot` 设置 |
| `ignored_autoloads` | 不随游戏导出的 autoload 名称 |
| `text_scan_extensions` | 需要按文本扫描的内容文件扩展名 |
| `extensions` | 分析和导出扩展脚本 |
| `tileset_tree_shake_dirs` | 内置 `tileset_tree_shake` 扩展提供：只保留实际使用 source 的 TileSet 目录 |
| `tileset_tree_shake_keep` | 内置 `tileset_tree_shake` 扩展提供：TileSet 中由运行时代码使用、必须额外保留的 source |
| `prune_on_export` | 是否在导出时启用 PCK 裁剪 |
| `prune_refresh_analysis` | 每次导出前是否重新分析 |
| `build_text_server` | 自定义模板使用 `adv` 还是较小的 `fb` text server |
| `build_platform` | SCons 目标平台；`auto` 跟随本机 OS |
| `build_arch` | 目标架构；`auto` 跟随当前 Godot 编辑器 |
| `build_extra_modules` | 自定义模板中手动补充的 Godot 模块 |
| `build_exclude_modules` | 自定义模板中手动排除的 Godot 模块 |

<details>
<summary><strong>导出时具体做什么</strong></summary>

每次导出前，插件默认重新运行分析，然后：

- 跳过不可达文件、`editor_only` 路径、`res://tools/` 和插件自身；
- 从导出态 ProjectSettings 中移除 editor-only autoload，不修改磁盘上的 `project.godot`；
- 按需从导出的 TileSet 中移除未使用 source；（通过扩展）
- 如果自定义 build profile 已经编译掉 navigation，则同步关闭导出场景里未使用的 TileMap navigation；
- 写出 `tools/export_prune_log.json` 供检查；
- 报告有多少被跳过的文件仍然列在导出包的 UID 缓存和类列表里；预设的排除列表去掉了分析认为要用的文件时报错（比如没有还原的 `set_preset_exclusions.gd` 列表）。

</details>

<details>
<summary><strong>自定义导出模板的判断</strong></summary>

`build_profile_gen.gd` 会综合报告中的引擎类、已用资源的内部类型、GDScript 中的引擎类标识符、项目设置中的对象，以及 API 返回类型/属性类型的闭包，生成 `tools/engine.build`。

3D、navigation、physics、advanced GUI、纹理转码器和 text server 等模块会按正向证据保留。若项目有反射调用、运行时类名或其他分析器无法看到的入口，可以通过 `build_extra_modules` 手动补充。

自定义模板必须实际测试。生成 PCK 后，用新模板运行它并检查 stderr。项目增加资源或功能后，旧的 build profile 可能已经过期；导出插件会检查一部分已知冲突，但不能替代完整的冒烟测试。

想在导出之前就发现过期，可以在测试里调用 `BuildProfileLint.left_out_uses(["res://game"], BuildProfileLint.PROFILE_PATH, {}, BuildProfileLint.unshipped())`：它读导出会打包的脚本，列出每一处用到了被 profile 去掉的类（列在 `disabled_classes` 里，或者被某个 `disable_*` 选项整体编译掉），格式是 `路径:行 uses 类名 (原因)`。`unshipped()` 像导出时一样重跑一遍分析器，返回导出不打包的文件（没有任何运行中的代码用到它，或者它只属于编辑器）：这样的脚本碰不到裁剪后的引擎，所以跳过。如果代码确实需要这个类，就重新生成 profile、重编模板。插件自己的检查用 `godot --headless --path . -s tests/run.gd` 运行。

</details>

<details>
<summary><strong>扩展</strong></summary>

项目有特殊资源规则时，可以在 `extensions` 中加入脚本。扩展可以接管某类文件的依赖提取、补充可达文件、解释 unused 原因，或在导出阶段定制资源和场景，也可以读取自己定义的配置项；例如上面的 `tileset_tree_shake_dirs` 和 `tileset_tree_shake_keep` 就属于内置 `tileset_tree_shake` 扩展。接口与内置例子位于 `addons/export_pipeline/analyzer/ext/`。

</details>

### 字体子集（可选）

一套中日文字体有 10–20 MB，游戏真正显示的字只占很小一部分。`addons/export_pipeline/fonts/` 把字体裁到这些字，外加以后的文案或内容包可能用到的常用字集。项目里没有 `res://tools/font_subset.json` 时它什么也不做：

```json
{
  "fonts": [{"source": "fonts_source/MyFace.ttf", "out": "fonts/MyFace.subset.ttf"}],
  "roots": ["game", "i18n"],
  "keep": ["ascii", "cjk_punct", "kana", "gb2312_1"],
  "meta_out": "fonts/MyFace.subset.json"
}
```

运行 `godot --headless --path . -s addons/export_pipeline/fonts/font_subset_run.gd`（需要 `hb-subset` 或 `uv`），加 `-- --check` 只检查不裁。收字的来源：翻译 CSV（除 key 列和 `?context` 列以外的每一列）、`.dialogue` 文件、脚本和场景里的字符串字面量（注释不会显示，不收）。可选的字集：`ascii`、`latin_ext`、`punct`、`cjk_punct`、`kana`、`gb2312_1`（3755 个常用汉字）、`jis_1`（2965 个常用汉字）。其他可选键：`skip`、`types`、`chars`、`chars_out`、`source_chars_out`、`meta`（原样写进来历文件）。测试里可以调用 `FontSubset.missing()`：列出游戏会显示、子集里却没有的字；项目没有配置、或者本机还没生成子集时返回 skip。完整字体放在带 `.gdignore` 的文件夹里，免得 Godot 导入并把它一起导出。

## 许可证

[MIT](LICENSE)，Copyright © 2026 univeous。
