# Ported drawings

These drawings come from [cpui-icons](https://crates.io/crates/cpui-icons) 0.4.1, file `src/lib.rs`,
Copyright 2026 Chenyme and DEEIX AI, licensed under the Apache License, Version 2.0.

Changes made here:

- Translated from Rust to Blood, as calls on `icons.Drawing`.
- Named by meaning in Vlad instead of by appearance.
- A dot is a filled disc instead of a small circle.
- The helpers `path`, `polygon`, `rounded`, `page` and `tray` in `shape.blood` are translated from the same file.

| Vlad | cpui-icons |
|---|---|
| `agent.shell` | `Prompt` |
| `meter.processor` | `Cpu` |
| `space.folder` | `Folder` |
| `space.home` | `Home` |
| `space.rocket` | `Rocket` |
| `space.star` | `Star` |
| `space.heart` | `Heart` |
| `space.flask` | `Flask` |
| `space.globe` | `Globe` |
| `space.database` | `Database` |
| `space.layers` | `Layers` |
| `space.bug` | `Bug` |
| `space.bookmark` | `Bookmark` |
| `space.package` | `Package` |
| `space.palette` | `Palette` |
| `space.monitor` | `Monitor` |
| `space.server` | `Server` |
| `space.bolt` | `Zap` |
| `space.leaf` | `Leaf` |
| `space.bulb` | `Lightbulb` |
| `space.terminal` | `Terminal` |
| `space.code` | `Code` |
| `space.cube` | `Cube` |
| `space.music` | `Music` |
| `space.camera` | `Camera` |
| `space.bag` | `ShoppingBag` |
| `space.flag` | `Flag` |
| `space.shield` | `Shield` |
| `space.wrench` | `Wrench` |
| `space.coffee` | `Coffee` |
| `space.flame` | `Flame` |
| `space.compass` | `Compass` |
| `space.building` | `Building` |
| `space.people` | `Users` |
| `space.award` | `Award` |
| `space.cloud` | `Cloud` |
| `space.phone` | `Smartphone` |
| `space.moon` | `Moon` |
| `file.folder` | `Folder` |
| `file.open_folder` | `FolderOpen` |
| `file.document` | `File` |
| `file.text` | `FileText` |
| `file.markdown` | `Markdown` |
| `file.blood` | `Droplet` |
| `file.code` | `Code` |
| `file.markup` | `AngleBrackets` |
| `file.style` | `Hash` |
| `file.json` | `Braces` |
| `file.settings` | `Settings` |
| `file.script` | `Prompt` |
| `file.table` | `Table` |
| `file.database` | `Database` |
| `file.image` | `Image` |
| `file.audio` | `MusicNote` |
| `file.video` | `Film` |
| `file.font` | `Type` |
| `file.archive` | `FileArchive` |
| `file.portable` | `FileText` |
| `file.binary` | `FileBinary` |
| `file.repository` | `GitBranch` |
| `file.lock` | `Lock` |
| `file.secret` | `Key` |
| `file.licence` | `FileLicense` |
| `file.container` | `Containers` |
| `file.package` | `Package` |
| `file.difference` | `FileDiff` |
| `format.heading_1` | `Heading1` |
| `format.heading_2` | `Heading2` |
| `format.heading_3` | `Heading3` |
| `format.bold` | `Bold` |
| `format.italic` | `Italic` |
| `format.strikethrough` | `Strikethrough` |
| `format.highlight` | `Highlight` |
| `format.code` | `Code` |
| `format.link` | `Link` |
| `format.image` | `Image` |
| `format.quote` | `Quote` |
| `format.callout` | `Callout` |
| `format.divider` | `Divider` |
| `format.table` | `Table` |
| `format.bullet_list` | `List` |
| `format.numbered_list` | `ListOrdered` |
| `format.task_list` | `Checklist` |
| `format.mathematics` | `Sigma` |
| `format.diagram` | `Diagram` |
| `format.outline` | `TableOfContents` |
| `action.add` | `Plus` |
| `action.remove` | `Minus` |
| `action.close` | `Close` |
| `action.confirm` | `Check` |
| `action.search` | `Search` |
| `action.replace` | `Replace` |
| `action.filter` | `Filter` |
| `action.sort` | `Sort` |
| `action.settings` | `Settings` |
| `action.theme` | `Contrast` |
| `action.keyboard` | `Keyboard` |
| `action.help` | `Help` |
| `action.information` | `Info` |
| `action.warning` | `Warning` |
| `action.failure` | `Error` |
| `action.success` | `Success` |
| `action.copy` | `Copy` |
| `action.cut` | `Scissors` |
| `action.paste` | `Clipboard` |
| `action.edit` | `Edit` |
| `action.delete` | `Trash` |
| `action.save` | `Save` |
| `action.undo` | `Undo` |
| `action.redo` | `Redo` |
| `action.refresh` | `Refresh` |
| `action.restart` | `RotateCcw` |
| `action.stop` | `Stop` |
| `action.more` | `More` |
| `action.menu` | `Menu` |
| `action.drag` | `GripVertical` |
| `action.new_file` | `FilePlus` |
| `action.new_folder` | `FolderPlus` |
| `action.new_terminal` | `Terminal` |
| `action.pin` | `Pin` |
| `action.unpin` | `PinOff` |
| `action.notify` | `Bell` |
| `action.mute` | `BellOff` |
| `action.lock` | `Lock` |
| `action.unlock` | `Unlock` |
| `action.history` | `History` |
| `action.download` | `Download` |
| `action.upload` | `Upload` |
| `action.branch` | `GitBranch` |
| `action.commit` | `GitCommit` |
| `action.compare` | `GitCompare` |
| `action.stage` | `PlusCircle` |
| `action.unstage` | `MinusCircle` |
| `view.show` | `Eye` |
| `view.hide` | `EyeOff` |
| `view.sidebar` | `Sidebar` |
| `view.hide_sidebar` | `SidebarCollapsed` |
| `view.split` | `SplitView` |
| `view.minimise` | `Minus` |
| `view.maximise` | `WindowMaximize` |
| `view.restore` | `WindowRestore` |
| `view.up` | `ChevronUp` |
| `view.down` | `ChevronDown` |
| `view.left` | `ChevronLeft` |
| `view.right` | `ChevronRight` |
| `view.move_up` | `ArrowUp` |
| `view.move_down` | `ArrowDown` |
| `view.back` | `ArrowLeft` |
| `view.forward` | `ArrowRight` |
| `view.collapse_all` | `CollapseAll` |
| `view.expand_all` | `ExpandAll` |
| `view.reveal` | `Locate` |
| `view.open_outside` | `ExternalLink` |

## Drawn for Vlad

`agent.claude`, `agent.codex`, `agent.working`, `agent.waiting`, `agent.finished`, `agent.idle`, `meter.graphics`, `meter.memory`, `meter.temperature`, `meter.usage`, `space.sun`, `file.rust`, `file.typescript`, `file.javascript`, `file.python`, `file.go`, `file.c`, `file.cpp`, `file.c_header`.

`space.sun` follows the measures of the cpui-icons `Sun`. `agent.claude` and `agent.codex` are simple
sketches that identify those products; their marks belong to Anthropic and OpenAI.

Three drawings come from Winc 0.1.970, file `crates/winc-app/src/icons/writing.rs`, licensed under the
Apache License, Version 2.0. They are translated from Rust to Blood and scaled to the grid used here.

| Vlad | Winc |
|---|---|
| `format.inline_mathematics` | `WritingGlyph::InlineMath` |
| `format.details` | `WritingGlyph::Details` |
| `format.date` | `WritingGlyph::Date` |
