# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Solution

`src/DiffEngine.slnx`

## Build and Test Commands

```bash
# Build (from repo root). Also packs: ProjectDefaults sets GeneratePackageOnBuild in Release.
dotnet build src --configuration Release

# Run all tests, which is what CI runs
dotnet test --solution src/DiffEngine.slnx --configuration Release --no-build --no-restore

# Run one test project
dotnet test --project src/DiffEngine.Tests/DiffEngine.Tests.csproj --configuration Release --no-build --no-restore

# Run one class, then one test
dotnet test --project src/DiffEngine.Tests/DiffEngine.Tests.csproj --configuration Release --no-build --no-restore -- --treenode-filter "/*/*/ClassName/*"
dotnet test --project src/DiffEngine.Tests/DiffEngine.Tests.csproj --configuration Release --no-build --no-restore -- --treenode-filter "/*/*/ClassName/MethodName"

# Or run the test project directly, which is the fastest loop and takes the same filter
src/DiffEngine.Tests/bin/Debug/net11.0/DiffEngine.Tests.exe --treenode-filter "/*/*/ClassName/*"

# Benchmarks, one project per assembly they reach into. --filter takes class or method globs
dotnet run -c Release --project src/DiffEngine.Benchmarks -- --filter "*TextDiff*"
dotnet run -c Release --project src/DiffEngineViewer.Benchmarks -- --filter "*Frame*"
dotnet run -c Release --project src/DiffEngineViewer.Windows.Benchmarks -- --filter "*"
```

**Off Windows:** use `--configuration Release-NotWindows` in place of `Release`, as the `unix` CI job does; packing is the `windows` job's. `Release-NotWindows` is a configuration of the slnx, not of any project: it builds the rest as Release and leaves out what only Windows packs or runs, which is the WinForms tray and the `DiffEngineTray` package project, the tray's and the WinForms viewer's tests, the WinForms viewer's benchmarks, `Packaging.Tests` and FakeDiffTool. A Debug build of the whole solution works off Windows too, since every `net11.0-windows` project sets `EnableWindowsTargeting`, and `dotnet test` in Debug passes over the two WinForms test projects there, which off Windows are neither test projects nor testing platform applications (their csproj files say why both).

**Benchmarks:** BenchmarkDotNet, run in process with a short job, both set in each project's `Program.cs`. Its default toolchain generates a project under `bin/` and builds it with one `OutDir` for everything it references; DiffEngine references the three viewer heads for build ordering, all three are named `DiffEngineViewer`, and they overwrite one another there, so the default cannot build. Three projects because of what each has to see inside: the library, the viewer's core (which links the library's sources, so one project referencing both finds every shared type ambiguous), and the WinForms head (which only builds for Windows). Each is signed and named in `InternalsVisibleTo`. A benchmark measures the product's own code path, and where a fix replaces a path rather than adding one, the benchmark is committed before the fix so the earlier number can be had again from history. Three iterations settle a cost that is out by multiples and not one that is out by a tenth: pass `--iterationCount` for that. The viewer project's `Native` classes turn the Linux head's real window, so they are left out of a run wherever there is no shim or no display, which is every run on Windows: they run in the `ubuntu:24.04` container the pixel snapshots reproduce in, under `xvfb-run`, by the command in `NativeFrameBenchmarks`' summary. The clock says little there, since the shim holds a turn to a sixtieth of a second, so they report processor time, the X server's, and what OpenGL counted as drawn.

**Test runner:** TUnit runs on Microsoft.Testing.Platform rather than VSTest, which changes two things about the commands above. Filters are treenode paths given after `--`, as `/Assembly/Namespace/Class/Test` with `*` for any segment; VSTest's `--filter "FullyQualifiedName~ClassName"` matches nothing and exits 5, so a filtered run that reports no failures may have run no tests. And `--nologo` makes any run report "Zero tests ran" and exit 5, whatever else is on the command line, so leave it off.

**SDK Requirements:** .NET 10 SDK (see `global.json`, at the repository root rather than under `src`). It also carries `"test": { "runner": "Microsoft.Testing.Platform" }`, which is what puts `dotnet test` on the runner described above. The project uses preview/prerelease SDK features.

**Target Frameworks:**
- DiffEngine library: net462, net472, net48, net6.0, net7.0, net8.0, net9.0, net10.0, net11.0 (Windows also includes .NET Framework targets)
- DiffEngineTray: net11.0 Windows Forms application, and net11.0 Linux and macOS heads, all on DiffEngineTray.Core (net11.0, every platform)
- Tests: net11.0 (net48 on Windows)

## Architecture Overview

DiffEngine is a library that manages launching and cleanup of diff tools for snapshot/approval testing. It's used by ApprovalTests, Shouldly, and Verify.

### The ecosystem

Five parties, three transports. The library runs inside the test process (embedded in Verify and
the others); the tray and viewer are separate processes; the ReSharper/Rider plugin
([jetbrains-plugin-verify](https://github.com/VerifyTests/jetbrains-plugin-verify)) embeds the
library inside the IDE. `docs/inline.md` is the durable, consumer-facing version of this map.

```mermaid
flowchart LR
    subgraph Test["test process"]
        Verify["Verify"] --> Engine["DiffEngine library"]
    end
    Tray["DiffEngineTray"]
    Window["DiffEngineViewer window"]
    Plugin["ReSharper / Rider plugin"]
    Owner{{"inline queue owner: whoever bound 3493<br/>first — the tray at login, else a viewer"}}
    Files[("source files and<br/>staged patch files")]

    Engine -->|"3492 moves, deletes (one way),<br/>when a tray is running"| Tray
    Engine -->|"3493 inline, settle, and diff,<br/>moves and deletes with no tray"| Owner
    Engine -.->|"launch with a patch file, or with<br/>a delete or a pair, when nothing owns 3493"| Window
    Tray <-->|"3493 list, accept, focus"| Owner
    Window <-->|"3493 listfull, accept, discard"| Owner
    Plugin -->|"3493 settle, after accepting"| Owner
    Owner -->|"InlineApplier"| Files
    Plugin -->|"InlineApplier"| Files
```

The failing-inline-snapshot flow: Verify builds an `InlinePatch` and calls
`DiffRunner.AddInlineAsync`. If something owns 3493 the patch goes over the socket and the owner
shows or focuses a window; if nothing does, the bundled viewer is launched with the patch in
a temp file (`--payload`, which the viewer deletes) and binds the port itself; if no viewer resolves (or `DiffEngine_InlineViewer=false`),
Verify stages `received`/`expected`/`.inlinepatch` files and the IDE plugin or a text diff tool
becomes the review surface. Accepting anywhere runs `InlineApplier` against the source file
(per-file cross-process mutex — safe concurrently from any process). A passing re-run calls
`SettleInline`, and any surface that applies a patch itself must call `SettleAppliedInline` — not
`SettleInline`, whose framework label is the running process's own and so never matches an entry
some other process queued, missing silently — or the queue owner keeps offering a snapshot that is
already in the source.

The source may be C# or F#, decided by the file's extension (`SourceLanguage.ForFile`) rather than
stated on the patch. `InlinePatcher` walks the same structure either way — a name, an argument
list, a chain hung off it — and everything per language sits on `SourceLanguage`: the lexing that
fills a `SourceScan`, what tells a declaration from a call, and how a literal is written and read
back. F# is the awkward one, because it has no raw string: its compiler hands over a triple-quoted
literal verbatim, line break after the opening delimiter and every line's indentation included. So
the same shape C# writes is written for F# too and the trimming is a convention -
`SourceLanguage.SnapshotValue` is the reader's half, and a test library that skips it fails every
F# snapshot against itself. Writing content at the left margin instead was tried and abandoned:
F#'s offside rule then rejects anything ending in a newline. The agreement is asserted by compiling
patched source with `dotnet fsi` and applying the trim there in F# (`FsCompilerRoundTripTests`),
because a belief about F#'s lexis is exactly the kind of thing a second copy of the same belief
cannot check. With both languages on the same shapes, the rendering and most of the parsing is one
implementation in `StringLiteral`; what is left per language is delimiter widening, which F# lacks
(FS1232), and the escapes a regular literal carries.

A patch is anchored to the call by `OriginalExpression`, the argument's source text from
`CallerArgumentExpression`, so a file that moved since the run still patches the right call. F#
does not implement that attribute (FS0202), so a producer sends `OriginalValue` — the argument's
value — and the patcher matches on what a literal parses to instead of on what it says. Same
anchor, one parse apart. With neither, the hint is all there is and a differing literal is taken
as the snapshot that changed, or a snapshot could be accepted once and never updated.
`MemberName` (`CallerMemberName`, which F# does implement) narrows on top of either: a call above
that member's declaration is not in it, so an identical snapshot in the test next door is not a
candidate at all, while the recorded line is still tried first so two snapshots in one member stay
apart.

A line names a call site only until something above it in the file changes, and accepting a
snapshot is exactly that. So whoever finds a queued entry by its line asks whose it is before
believing it. A settle that hits an entry queued from another member leaves it alone unless the
value settles it, and a failing re-run whose key names nothing looks for the entry of its own
call site (`InlinePatch.IsSameCallSite`: member, test, mode and anchor) and takes it to the line it
is at now, rather than queueing a second one beside it. `InlineStaging` asks the same of a staged
trio, and scopes a settle to the running framework (`InlineStaging.Settle`), which
`InlinePatchFile.Write` labels a staged patch with.

Those questions are for an edit nothing reports. An accept the queue's owner makes is reported: an
applied patch says which lines it moved (`InlineApplyResult.MovedFrom` and `MovedBy`, read off the
source before and after by `SourceScan.LinesMoved`), and the owner takes what is still pending for
that file to the lines its call sites are on now (`InlineQueue.Rebased`), so the key stays right
and the run after an accept finds its entries by it. It is a step of its own, after the outcomes
of a file are recorded and never part of recording one, because a batch finds what it claimed by
its variants and an entry at another line has others. The viewer does it to its list where it
stands, an entry at another line being the same texts and diff under another key, and brings
along the keys its batch holds (`AcceptBatch.Remaining` and `Only`) and the entry being read.
Inside a batch the applier does the same for itself: each patch is asked about the line the edits
before it moved its call site to, since an Append has nothing but its line. A key therefore
changes under whoever is showing the queue, which is why `RemoteInlineHost` takes an accept to
have failed only where the entry under its key says why. An accept applied by another process,
the IDE plugin among them, moves the lines and tells nobody which.

What the patcher writes has to compile where it lands, and three shapes did not. F# measures a
continuation from the column the call's expression starts at, not from the line's indentation,
whenever something precedes the call on its line (`do!`, `let! x =`): the offside rule
(`SourceLanguage.IndentationIsSyntax`, and the shapes are in `FsCompilerRoundTripTests`). An
appended `Snapshot` call goes in front of `ToTask`, `ConfigureAwait` or `GetAwaiter` in either
language, none of which returns something to call it on. And a `Remove` of
`settings.Snapshot("old");` takes the statement, since `settings;` is none, while one whose value
is awaited, assigned, returned or passed takes only the call. A Remove of a call with a line to
itself keeps that line, empty, when the line under it holds a Snapshot call: the same Remove is
applied once per framework, and a sibling with the same literal would otherwise come up onto the
recorded line and lose its own. F# lexes inside a block comment, so the scanner steps over
strings, char literals and `(*)` there, and over a double backticked name in code, all held to
`dotnet fsi`. An `InlinePatchFile` says an original value is present and empty on a line of its
own, since an older reader skips a line it does not know and rejects a known field that is not
base64. A snapshot's key is built once an entry.

An accept reads, lexes and rewrites the whole source file, and the rewrite is what costs: a file
written a moment ago is scanned by whatever watches the drive before the next thing can open it,
so five hundred snapshots in one 600 KB file were half a minute of writes around a second of
patching. `InlineApplier.ApplyAll` takes patches together: each file is read once, its patches are
applied in memory in the order given, each to what the one before it left, and it is written once
through the same temporary and swap, with the file's lock and mutex held from the read to the
write. Every patch is told what `Apply` would have told it in turn, and `Apply` is the one-patch
case of the same code. One thing can only differ: a write that fails fails every patch that
edited, and any other that would have had to edit the file as it was read, while the rest keep
what is true of the file. Both batches use it, a file at a time (`AcceptBatch.Together` in the viewer,
`OwnedInlineHost.AcceptEvery` in the tray). Each patch that edits is asked about once the file is
patched in memory and before its one write, with the file's lock held: one no longer wanted,
discarded or settled while the file was waited for, is `InlineApplyStatus.Withdrawn`, the file is
patched again from what was read without it, and a batch counts it as nothing. The viewer answers
from `host.State` without the session's lock, because a wire accept applies inside that lock and
would wait on the file while the question waited on it; the tray answers under its gate. A `SourceScan` rents its map
from the pool and is disposed for that reason, and keeps its spans as sorted lists rather than
hash tables. A batch lexes a file once and carries the scan from one editing patch to the next
(`SourceScan.Edited`): lexing starts again at the edit's line, never at a line that follows a
backslash, and rejoins the old scan at the first line start both have as code. `SourceScanTests`
holds it to a whole scan over random edits, and a lexer change that looks across a line break in
a new way has to extend `RestartFor`. `CanAnchor` and `CanApply` are answered from the last dry
run's scan while the file's length and write time stand, with no lock, for a file that had been
left alone three seconds when it was read.

Two more shapes of what the patcher writes. A statement a Remove takes whole keeps its line,
empty, over a Snapshot call, as a chained call's does. An Append whose recorded line names no
call is refused, to be run again, when more than one call in the member could take it, and
passes over a call given a variable that `Snapshot` is called on: taking the first was the wrong
call half the time, silently. The holes of an F# interpolated string are lexed as code.

A passing inline verification clears its staged trio (`InlineStaging.Clear`), which walked the
project's whole `obj` tree to find the `VerifyInline` directories. The list of those is now kept a
second, per project, and dropped at once when this process stages anything; the caller's own
directory and each known directory's write time are still checked on every clear, which is what
the comment there about not caching "nothing staged" asks for.

### Core Components

**DiffEngine Library (`src/DiffEngine/`):**
- `DiffRunner` - Main entry point. Launches diff tools via `Launch`/`LaunchAsync` methods and kills them via `Kill`. Handles process lifecycle.
- `DiffTools` - Registry of available diff tools. Maintains lookups by extension and path. Initialized from `Definitions` and ordered by `OrderReader`.
- `Definitions` - Static collection of all supported diff tool definitions. Each tool is defined in `Implementation/` folder.
- `Definition` - Record type describing a diff tool: executable paths, command arguments, supported extensions, OS support, MDI behavior, auto-refresh capability.
- `DiffTool` - Enum of all supported diff tools (BeyondCompare, P4Merge, VS Code, etc.)
- `TextDiff` (`TextDiff/`) - The line diff behind a failure message and behind every text pair the viewer shows, which links these files. Myers in linear space over line ids, with three things in front of the textbook. Lines only one side has are marked changed and taken out first (`LineDiff.DiffShared`), since they cannot be unchanged and Myers costs by edits: a re-indented snapshot was all edits, four seconds for 40,000 lines. A diff has a budget of searching (`MyersDiff.Budget`, about a sixth of a second), counted in work rather than lines so that nothing quick is given up on for being long; past it a search settles for a split, which is still a correct diff and may not be the smallest. And a search that settles having passed nothing looks for where the start of each side is in the other (`TryDisplaced`), because a block moved further than the search went lines up on a diagonal it never reached. Up to 10,000 lines between the two sides a diff is always minimal. Past the budget, a search that settles first asks `LineAnchors` for the longest run still in order of the lines each side has once, and splits at all of them, so the same lines in another order keep that run rather than whatever the search had reached; texts made mostly of repeated lines have few such lines and gain little.
- `ResolvedTool` - A diff tool that was found on the system with its resolved executable path.
- `BuildServerDetector` - Detects CI/build server environments to disable diff tool launching.

**DiffEngineViewer (`src/DiffEngineViewer/` plus three heads):**
- Cross platform GUI diff tool. Reviews inline snapshots and plain two-file diffs.
- `src/DiffEngineViewer/` is a **library** (`DiffEngineViewer.Core.dll`) holding everything that is
  not a renderer. `src/DiffEngineViewer.{Windows,Mac,Linux}/` are thin `Exe` heads, one package
  each, all named `DiffEngineViewer` so the launcher can resolve the executable by name.
- One package per OS rather than one portable one, because WinForms must be named as a framework
  dependency and such a package cannot start on macOS or Linux.
- Bundled inside DiffEngine.nupkg under `tools/viewer/{rid}/`, so inline snapshots work with no
  extra install. `DiffEngine.csproj` maps each RID to the head that renders on it.
- `ViewerSession` is a pure state machine over an immutable `SessionState`. `ScreenBuilder`
  projects that into a `Screen` (already sliced to the visible rows), which `AsciiRenderer` draws
  as text and each `IViewerWindow` draws as pixels. Every renderer consumes the identical
  structure, which is what makes the text snapshots meaningful and keeps three renderers honest.
- `ViewerProgram.Run(args, OpenWindow)` owns the loop for all heads. A head is a `Main` that
  chooses a renderer; nothing else about the app is per platform.
- `SessionHost`, `ScreenCache`, `IViewerWindow`'s base `IHeadWindow`, `OpenWindow`,
  `ClipboardPump` (driven by `ClipboardCopy`), `WindowPlacement` and `NativeResolver` are
  PlatformHeads.Core's, the kernel BuildMonitor shares, in the `PlatformHeads` namespace;
  `Directory.Build.props` names the generic ones for the viewer's state and screen, and
  `DiffEngineViewer.Benchmarks.csproj` again, since it imports nothing above it. A fix to any of
  them goes there. `SessionHost.Mutate` throws when a mutation mutates again, which silently undid
  the outer one.
- The loop presents sixty times a second and builds a screen only when the state is another one.
  `ScreenCache` keeps the last `SessionState` and its `Screen`: a state is immutable and only ever
  replaced, so the same reference is the same screen, and building one a frame was the whole
  queue's labels and tooltips, megabytes a second, from a window nobody was touching. Handing a
  head the same `Screen` is also how it learns nothing changed, with no comparison: the WinForms
  head and `ScreenPayload` both stop at the reference. The queue column is walked to slots that say only where each row is, and the slice that fits
  is what is described; labels are decided over the whole queue once and kept against its list,
  so a list is never changed after it is put in a state. `ScreenPayload` cuts a row at
  `Screen.PaneCells`, half the window and a cell, which holds while both native heads split the
  panes equally. So anything a screen depends on has to be
  in the state. A spinner or a picture landing is a head's own business and redraws on its own.
- Windows renders with **WinForms** and loads no native library. It is pumped through
  `Application.DoEvents` rather than `Application.Run`, so the shared loop stays shared. Only the
  grid and the pane scrollbar are owner drawn: the footer, the context menu and the tooltips are
  real controls, so they get the OS's keyboard handling, theming and screen reader support. The
  scrollbar is PlatformHeads.WindowsForms' `PaletteScrollBar`, in `Palette.ScrollBar`, since the
  Windows 11 theme draws no arrows on a native bar the pointer is not over, and a press on it holds
  the thread in no loop. The menu is
  still projected from the same `Screen.Menu` the other heads draw. A pane's header too long for
  its pane is cut to whole cells with an ellipsis in the last, the left one a gap short of the
  right pane (`ViewerCanvas.HeaderShown`), as the Linux head's table cuts its own. A capture's
  caller asks `FormsViewerWindow.MeasureGrid` for the grid a screen's footer leaves. A row is handed to GDI+ cut to
  the cells its pane has, and one more (`RowText.Shown`, read from the front of the row and cut
  before it is segmented): GDI+ lays out every character it is given before it clips any, so 72
  rows of 2,000 character lines were 15 ms a paint, and a megabyte line 24. A picture zoomed to
  half its own size or less is copied out of one scaled copy, made on the pool and kept in
  `ImageCache`'s composite slot with pan out of the key, where it was scaled from full resolution
  on every paint, 50 ms for a 4000 by 3000 pair. Between half and full size nothing is kept, since
  the copy would cost up to the decoded picture again. Frames are handed over from inside user32's
  own loop, a resize's or a move's, and `Present` stops that timer.
  An Alt chord is no command. A held key gives one accept or discard (the repeat flag, read in
  `ProcessCmdKey`, for what `ViewerSession.ChangesQueue` names), while navigation keeps its
  repeats. The form is a `HeadForm` from PlatformHeads.WindowsForms, which opens it where it was left, turns a close into a request, brings a maximised window back maximised, keeps frames coming inside user32's own loops (`ViewerForm.Frame` hands it `ModalFrame`), and idles in `WaitForFrame`: the loop waits there on the message queue and its `LoopWake` together, until input, a change of state or a window command, which `MessageHandler` and `OwnerLink.Commanded` set it for, and no longer than a frame while a spinner is up. It woke sixty times a second with nothing to do. A fix to any of that goes to PlatformHeads. The footer wraps its buttons, and
  gives a status with no room beside them lines of its own under them (`LayOutFooter`), as the
  other two heads do; the buttons are the footer's own children, and a taller footer comes off the
  canvas, which reports the rows it has left. A decoded picture is kept premultiplied, as the
  buffer it is painted into is, which took a paint between half and full size from 15 ms to 9.
- macOS renders with **AppKit and Core Text** (`native/swift/`), Linux with **raylib and Dear
  ImGui** (`native/`). Both implement the same C ABI, so the managed interop layer is identical.
- macOS took the same treatment as Windows: a real menu bar, an `NSMenu` context menu, `NSView`
  tooltips and an `NSScroller`, with `NSApp.appearance` set to `darkAqua` so they match the drawn
  grid. The cost is that none of them exists in `deview_capture`, which makes no window — hence
  `PixelTests.ContextMenu` being skipped there, and the scroller taking its strip out of the
  renderer only when a window exists. AppKit's own loops run inside the pump, so the managed loop
  waits them out. The scroller is PlatformHeadsMac's `KnobScroller`, which follows a drag of its
  knob as ordinary events for that reason, where AppKit's tracking loop left the panes still until the knob was let
  go. A live resize is the same kind of loop and still draws the rows sliced for the old size:
  doing better takes a frame callback the C ABI does not have. Keys and clicks are queued in
  `Runtime` and handed over one a poll, as the WinForms head does and for its reason. The footer
  wraps its buttons, and puts the status on a line of its own when there is no room beside them.
  The font has `calt` and `liga` off, so `<>` or `!=` in a snapshot is drawn as the characters it
  holds. A spinner invalidates only its own rectangle, but since macOS 11 a view with an automatic
  backing store may be handed its whole bounds anyway, so the renderer answers a turn two ways:
  `dirty` and `shows` leave out what the context's clip cannot reach, where it is narrowed, and
  `lines` and `earlier` keep the `CTLine`s the last two draws made, keyed by the text's bytes and
  by which colour object, so a draw that changes little lays out little. An enlarged picture below
  its own size is drawn from a copy at that size (`reduced`), made on the work queue in the fitted
  copy's slot, except in a capture, past its own size, or when both panes name one picture. None
  of this head can be compiled or run from Windows: the macOS leg of CI's `unix` job is the first build, and
  its OSX baselines come from that job's `received-*` artifacts. Its pixel snapshots only capture,
  so they exercise none of the clip test and none of `reduced`, and send no input. What the view
  makes of input is `native/swift/Tests/DeviewTests`, which the same job runs with `swift test`:
  real `NSEvent`s handed to a `ViewerView` drawn into a bitmap, and what the next poll would hand
  over read back. No window is made, so popping a menu, the pump and hiding are still untested. A
  test that draws a picture draws the frame as a capture first (`ViewTestCase.draw`), since the
  view's own draw only starts the decode. A picture or a scaled copy that lands
  during a draw clipped to less than the window is owed a whole redraw, which `takeFinished`
  reports at the next present. The pump returns as soon as an event leaves input, and waits a
  tenth of a second for a window that is ordered out, miniaturised or covered, which the managed
  side is not told. A wheel is told from a trackpad by `hasPreciseScrollingDeltas`, and a
  control-click is taken in `mouseDown`, since the view has no `NSMenu` for AppKit to ask for.
  A drag moves the centre the frame asked for and clamps it to the wider of the two panes'
  ranges (`PictureSpace.dragged(by:other:)`), with the same arithmetic in the shim and in
  WinForms (`PicturePlacement.Dragged`): clamped to the dragged pane's own range, a drag pulled
  the other pane's picture into it. `grid(for:)` reports no more rows than the last window draw
  left the body under a tall footer. A repeat of a held key is
  dropped for accept, accept all and discard. A picture both panes name keeps a scaled copy for
  each pane (`Picture.spare`), since the panes can be a point apart in width and one copy was
  made again for each in turn without end.
- Linux draws its own menu, so it keeps that baseline. Its tooltip and pane scrollbar are ImGui's,
  the scrollbar being `ScrollbarEx` driven in rows rather than pixels so its travel is exactly
  `ViewerSession`'s clamp. Its footer wraps as the macOS one does (`LayOutFooter`), with two
  Linux-only scenes for it in `PixelTests`. Characters JetBrains Mono lacks are drawn from the
  machine's fonts, found through fontconfig, which is loaded at run time rather than linked and
  only once a character on screen needs it. A capture never uses them: it draws with the embedded
  font alone, so no baseline depends on what is installed (`PixelTests.OutsideTheFont`).
  Accept-all is `a` with Shift held, read from the key rather than from the case of the letter,
  which Caps Lock also changes. A turn of the loop is not a frame on the screen. `deview_present`
  builds a frame only when something one is built from has arrived - another screen by its bytes,
  the pointer, a key, the window, a decode, a font, a tooltip's delay, a picture's file written
  again - or a second of built frames has yet to come out the same, which is what a spinner fails.
  It draws a built frame only when its draw lists differ from those of the frame on the screen
  (`Fingerprint`), or the window cannot be taken to show what was last drawn (`stale`: resized,
  shown again, or asked for by the window system through GLFW's refresh callback, which raylib
  leaves unset). Every turn ends in `Rest`, the wait and the event read `EndDrawing` did for a
  frame it had drawn, so the loop still turns sixty times a second and `EndDrawing` is not called.
  Drawn every turn, an idle window under a software rasteriser took more than half a core, and all
  four of the rasteriser's threads at 4K. Anything new that `BuildFrame` reads has to be asked
  about in `deview_present` before a window is left alone, or the window keeps the frame before.
  The checkerboard is one quad of a two by two texture set to repeat, behind a picture that has a
  pixel to see through, which the decoder looks for as it decodes: it was a quad a dark square,
  113,000 triangles a frame at 4K, behind opaque pictures too. Input comes from GLFW's mouse
  button, scroll, key, character and cursor-enter callbacks, set over raylib's and still calling
  them, not from raylib's state read once a frame: a press and release that arrive together were
  never seen that way. Presses go to ImGui in order and keys to the managed side one a poll, and
  those queues are among what `deview_present` asks before leaving a window alone. A control chord
  is read by what its key types, a layout with no Latin letters falls back to position, and arrows
  and paging repeat. A pointer that has left the window is nowhere to ImGui unless a button is
  held. A label with `##` in it is drawn by the shim over an item given no text, since ImGui hides
  what follows the mark. Pictures get mipmaps on the decoder thread and are sampled from them
  under half size, and one past `GL_MAX_TEXTURE_SIZE` is not drawn. The window is scaled by GLFW's
  content scale (`Xft.dpi` over 96), read once and without `FLAG_WINDOW_HIGHDPI`; a capture never
  is, and `MeasureGrid` reports the cells of the last window frame. An Xvfb used to check a layout
  or a scale needs `-noreset`, or the setting is gone before the viewer connects. A held key
  repeats only navigation (`Repeats`); accept, discard and the rest act once. A hidden window is
  neither built nor drawn: it still takes in decodes and fonts, and the first present after it is
  shown draws. Sampling is set by GL filter directly, because raylib's bilinear on a texture with
  mipmaps is `GL_LINEAR_MIPMAP_NEAREST` and works out a level for every pixel: plain linear from
  three quarters of a picture's size up, and mipmaps made only for a picture drawn smaller than
  that, on the decoder thread when first needed. A picture past `GL_MAX_TEXTURE_SIZE` is brought
  down to one that fits as it is read. `PixelTests` has two tests that show the window and count
  draws through a GL query, `AWindowLeftAloneIsNotDrawn` and `AHiddenWindowIsNotDrawn`, and a
  third that shows it to ask for its rows, `ATallFooterTakesRowsFromTheBody`. A minimised window
  is left alone as a hidden one is. `MeasureGrid` reports no more rows than the body had room for
  in the last window frame plus the model's eight chrome lines (`chromeRows`, kept in step with
  `ScreenBuilder.Chrome` here and in `Renderer.swift`), so a footer taller than its allowance
  takes rows from the body and not from under it.
- Group headers fold. `SessionState.Collapsed` holds `QueueItem.GroupKey`s and `QueueProjection`
  skips their members, so the marker rides in the label and no head or ABI field knows about it.
  Whether an entry is hidden is always read back out of `VisibleEntries`, never recomputed — the
  rules about when a header exists at all live in one place and must stay there. A fold is a view:
  `AcceptAll` still sweeps what it hides, which `CollapseTests` pins.
- Accept-all goes a step at a time, because it takes as long as the queue is long.
  `ViewerSession.BeginAcceptAll` records an `AcceptBatch`, and `AcceptAllRunner` claims an entry
  under `SessionHost`'s lock (`ClaimNext`), applies it outside (`ApplyClaimed`), and records it
  under the lock again - snapshots before files, since whether a delete is held turns on how the
  snapshots went. A snapshot is claimed with every other one the batch still has to do in the
  same source file (`AcceptBatch.Together`), and they are written with one read and one write,
  each still with an outcome of its own: a step is a file where a file has several. The render loop takes that lock every frame, so one transition over the queue
  froze the window for the whole batch. A window's batch runs on a worker, a wire `AcceptAll` on
  its listener thread, and `ViewerSession.Apply(AcceptAll)` is the same steps back to back, which
  is what the tests drive. Owners put `AcceptProgress` on their listings - the tray completes each
  snapshot with `InlineQueue.AcceptInBatch` rather than all at the end - and `OwnerLink.Run` lists
  beside an in-flight send rather than after it, so an attached window follows the owner's batch.
  While `SessionState.Progress` is set the status line shows it and the window refuses anything
  `ChangesQueue` names. "Accept all in" a header is the same batch over that header's members
  (`BeginAcceptGroup`, `AcceptBatch.Only`), not a transition of its own: in a queue of one solution
  the header's group is the whole queue. So it goes by the batch's rules, a snapshot the applier
  would not take staying in the queue with what the applier said, and it counts as still needing
  review only its own members. The bulk discards are the same batch with `Discarding` set:
  snapshots and pending deletes go as it begins, since nothing of theirs is on disk, and each
  move's received file is thrown away outside the lock. A discard under way is on an owner's
  listings as the same counts and a `discarding` line, which an older reader skips and so takes
  for an accept; an attached window says "Discarding n of m" and refuses what changes the queue.
  No inline transition rebuilds the whole list any more. An arrival, a settle, a
  discard and a single accept read what changed off the `InlineQueue` before and after, whose
  untouched items come back as the same instances, and edit the list where it stands
  (`TryRebuildChanged`), with `RebuildWhole` as the fallback and as what the tests hold it to.
  A batch's record step asks `InlineQueue.AcceptInBatch` of a queue holding the claimed entry
  alone and takes that entry out of the list, or marks it, where it stands. Rebuilt an entry, the
  bookkeeping grew with the square of the queue, seconds and gigabytes for 2,000 snapshots. For
  the same reason which entries are visible is found by `QueueProjection`'s one walk without
  describing the rows, and not asked at all when nothing is folded.
- Images (`Images/`, extensions in `DiffEngine/Viewer/ImageExtensions.cs`, linked into the viewer so
  the tool registration and the renderer cannot disagree) are a side, not a mode. `FileSide.Read`
  decides text or picture **by extension**, because the expected side of a new snapshot has no bytes
  to sniff, and `ImageRows` produces the same aligned `Row` lists `DiffRows` does — one per property,
  coloured against the other side. So every head compares images today with no ABI change. Whether
  the two are the same file belongs to the pair rather than to a side, so it is the status line.
  `Pane.Image` is an **enrichment**: all three heads paint the picture under those rows, each with
  its toolkit's own decoder (GDI+, ImageIO, raylib), so *which formats draw* is per platform while
  *what the comparison says* is not. Nothing about a comparison may become expressible only through
  the picture, or the text snapshots stop describing what a head without that decoder shows. All
  three fit from `ImagePane.Width/Height` — the file header's numbers, not the decoder's — one blank
  line under the pane's rows, so the placement rule lives once. Headers are sniffed by hand
  (`ImageHeader`) rather than by System.Drawing, which does not exist on macOS or Linux.
- No head decodes or scales a picture on its UI thread: WinForms on the pool (`ImageCache`, both
  the decode and the composite), macOS on a serial `DispatchQueue`, Linux on a decoder thread with
  only the texture upload on the GL thread. Each draws the same spinner where the picture will be
  centred until it lands - a dim ring and a brighter quarter turning once a second - and so does a
  pane whose `ImagePending` the model set, which is a document's page `DocumentWatch` has not
  drawn yet: there is no path or size then, which is why it is a flag of its own (ABI 10). A
  capture does everything there and then and stands the spinner at twelve o'clock, since it draws
  one frame that has to come out the same every time (`ViewerCanvas.Synchronous`, the Swift
  renderer's `capturing`, `state.capturing` in the shim). A spinner turns by repainting only its own
  rectangle: WinForms and macOS redraw only when something changed, and the frame is otherwise
  unchanged for as long as a page takes. On Linux it turns by being there: a frame with a spinner
  in it differs from the one before, so frames go on being built and drawn while one is up.
- Documents (PDF, docx, xlsx, pptx, and SVG and maps drawn beside their text) need **`src/DiffEngineViewer.Documents`**,
  a separate assembly with Morph, Morph.PDFium, Skia, GeoConvert and the OpenXml SDK behind it: tens of MB per
  RID. So it ships only in a `documents/` folder of the three tool packages and of each RID's tray
  package (at `viewer/documents/`, which the viewer beside it finds one directory up), never in
  DiffEngine's bundle. `Documents.targets` adds it, and only to RID-less builds and to the tray
  heads' RID builds (`DocumentsInRidBuild`) - the bundle is the only other per-RID publish -
  which is the same switch the Mac and Linux heads use for their own natives. Its natives and `.pdb`s
  are trimmed inside that project, from the items `deps.json` is generated from, because
  `AssemblyDependencyResolver` refuses a folder whose `deps.json` names a missing asset for the
  running RID.
  - `DocumentPlugin.Find()` looks for the folder; absent, it is null all the way down and every
    file reads exactly as before. Present, it loads on first use into a `DocumentLoadContext`, one
    per process (PDFium's lock is a static of its assembly), through two methods bound by name with
    BCL types only. It is **handed** to every reader from `ViewerProgram` - `FileSide.Read(path,
    documents)`, `TrackedEntry`, `TrackedWatch`, `OwnerLink`, `MessageHandler` - never found by
    each, so a test process does not read with whatever folder sits beside it.
  - In process, by choice: a native fault in PDFium or Skia ends the window. A hang is given up on
    once `DocumentWatch.Timeout` passes with nothing coming of it - counted from the last page to
    land, not from the start, so a long document that keeps landing pages is never left behind. A
    PDF left behind holds PDFium's lock until its call returns, so PDFs wait for that
    (`AwaitPdfium`) rather than failing: nothing is recorded against a document for a reason that
    is not about it. The same goes for a copy that could not be written. Both throw out of `Pump`
    before anything is marked as started, and `Turn` says why, once, and tries again - the loop
    never ends on a fault, which used to stop every document until the viewer was restarted.
  - Both sides of the entry on screen are drawn at once, a `Call` each with a clock and a
    left-behind flag of its own. Drawn one after the other, the right pane was a spinner for every
    page of the left. Two Office files take a core each; two PDFs take turns at PDFium's lock, which
    is held only while a page is rasterised, so they too finish in about the time of one. Two PDFs
    are started one behind the other, the second once the first has landed a page, because blame
    is told from whose pages stopped first: when one stops inside PDFium the other stops at the
    lock, and the one that ran out of time first is given up on while the other is put back as
    not started, with nothing recorded against it. `pdfiumHeld` is a count of PDFs left behind and
    not yet returned. A call left behind is stopped where its next page lands, by throwing from
    the page callback, which is the one place it can be.
  - `FileSide.Read` only hashes a document, because it runs on the listener thread a test process
    waits on. `DocumentWatch` (owned, attached and file modes) does the slow part, for the entry on
    screen only - never the next one ahead of time, because a call into Morph or PDFium cannot be
    stopped part way through a conversion or a page, and one drawing ahead was one the reader
    waited behind when they picked another entry.
    It works from a copy taken
    under the cache's hash directory, checked against the hash, so nothing holds a lock on the user's
    file and what is drawn is what the hash says. Text replaces the entry once both sides are read
    (`ViewerSession.TextRead`, by reference, as `Refresh` does); pages go into
    `SessionState.Renders` by content hash a page at a time, so they never rebuild an entry or close
    a menu, and `Sync` never undoes them.
  - A page is an ordinary `ImagePane` pointing at a png, so no head and no ABI field knows what a
    document is. Both view halves `ScreenBuilder.PaneRows` and the heads place the page under the rows
    that are left; everything that scrolls a pane uses `PaneRows`, the queue column `BodyRows`.
    Which page shows and which differ is said in the headers and status line, for the reason above.
    `r`, `[` and `]` are additive `DeviewKey` values, as `m` was: no `DEVIEW_VERSION` bump, and the
    footer buttons reach the same commands from a shim built before them.
  - DiffEngine offers the viewer `DocumentExtensions.Routed` only when `ViewerDocuments.Beside` finds
    the folder by the resolved exe (beside, one up, or in the tool store behind a shim). That is
    the paged formats and every map. Which maps need it is EmptyFiles' call: a `.topojson`, a `.wkt`
    and the binary ones are no text extension to DiffEngine, while `.geojson`, `.gpx` and `.kml` are
    (since EmptyFiles 8.20.0), so like `.svg` they are offered to any text tool with or without the folder.
  - A map is drawn as an SVG is, one picture with no page commands (`DocumentFile.IsDrawn`). Its
    text is the file for the text formats and GeoJSON read out of it for the binary ones
    (`DocumentFile.IsSource`), so a FlatGeobuf is read by `DocumentWatch` as a PDF is but draws
    as an SVG does. Those are two questions, and an SVG answering both the same way hid that.
  - A third question is `DocumentFile.IsMap`: drawn from coordinates, so it can be drawn in more
    than one `MapProjection`. `SessionState.Projection` is the window's, and its name is all that
    crosses to the documents assembly. Pages are kept under `DocumentPages.Key`, the content hash
    and for a map in a chosen projection that too (`HASH.Goode`), each drawn into a folder of its
    own: a page is a path to the heads, which keep what they decoded from one, so the same path
    rewritten would be the picture they already hold. `Auto` is the bare hash, where everything
    always was.
  - `DocumentRenderer.Guard` is where a damaged file is put into words: "Not a readable Word
    document: it is not a zip archive, or was cut short" rather than whatever the library that
    gave up on it said about its own insides. Only what a damaged file causes is put that way; a
    locked file, a missing native or memory running out is said as thrown, since calling the
    document unreadable for those sends the reviewer to a file with nothing wrong with it.
    `CorruptDocumentTests` holds every extension to it, through the real folder.
- `ViewerPreferences` is what is remembered between runs, a `key=value` file beside the tray's
  settings: the window's `WindowPlacement`, `SessionState.Drawings` (text, picture or both, **per
  `DocumentFormat`** rather than one for the window) and the map projection. Handed to
  `ViewerProgram.Run` as `DocumentPlugin` is, so a test process remembers nothing unless a test
  gives it somewhere to. The loop applies it before the window opens and saves view settings on
  every frame that did something (a no-op unless they changed), and the placement whenever the
  window is about to stop being on screen - not only at exit, because a viewer hidden behind a
  tray ends with the session. A placement is in whatever units the head that reported it counts
  in, and only that head reads it back; each ignores one that no longer fits a screen it has.
- Zoom is the entry's, not the window's (`ViewerSession.Open` puts it back), and makes the bargain
  images do. `SessionState.Zoom` is a `PictureZoom` step - steps so keys, buttons and wheel move
  between the same sizes - relative to the **fit**, the one size all three heads already agree on.
  `SessionState.Pan` is one point for both panes, as fractions of the picture, which is what makes
  the two sides show the same part. The model does not know how many pixels a pane has, so a
  head clamps the centre when it draws and reports a drag as the centre it left (`ViewerInput.PanX`),
  measured from where the button went down. Which wheel notches are zoom (over a picture, or with
  control held) is also a head's call, since only it knows what the pointer was over. Past its
  own size a picture is drawn as its pixels. The status line says the zoom, for the reason it
  says a selection.
- A pane's context menu (`ViewerSession.OpenPaneMenu`, `MenuState.Pane`) is copying only, and
  leaves the selection alone where a queue row's selects the row: copying what was dragged across
  is why it is opened. It hangs where the pointer was, which only the head that took the click
  knows, so the overlay's `Row` is -1 and each head remembers the point.
- Text selection is a view, and makes the same bargain images do. A drag arrives as both of its
  ends at once, in rows of the whole side rather than of the visible slice: a head knows the scroll
  top it drew the press with, so only it can resolve one that spans a wheel notch, and reporting
  the pair every held frame rather than press/move/release events is what makes a whole
  press-drag-release inside one frame arrive whole. `SessionState.Selection` names the entry it was
  dragged in, so a stale one stops existing (`LiveSelection`) rather than needing a clear on every
  transition, one of which would eventually be missed. `Row.Selection` is the run to highlight,
  which the three pixel heads draw and `AsciiRenderer` cannot - a character grid has no way to
  invert part of a line without changing its width - so what the model universally states about a
  selection goes in the **status line**, where every renderer draws it, and the highlight is the
  enrichment on top. A copy waits in `SessionState.Clipboard` and the loop offers it to the
  window through `ClipboardPump` for a few frames, since a Windows clipboard another process holds
  refuses a set outright, and handed over once from inside the mutation it was lost while the
  status said it had been copied. Copying is `IViewerWindow.SetClipboard` rather than a `ViewerActions` member,
  because a clipboard belongs to a toolkit the way a window does, and it is answered before the
  owner link: the text is already in this process.
- Columns are cells of `CellGrid`, decided in the model rather than by any head's fonts: a wide
  character (CJK, fullwidth, emoji) takes two, a combining mark or joiner none. Every head draws a
  row as `CellGrid.Segments`, each at its column, rather than as one string - a row of plain text
  is one segment at column 0 - so a character a fallback font draws at its own width moves nothing
  after it, and the highlight, the hit test and the copy count the same cells. Selection ends snap
  to cluster boundaries (`CellGrid.Snap`), so a wide character is taken whole or not at all.
  What can go in a run is asked of the embedded font (`FontCoverage`, out of its cmap and hmtx):
  a glyph at the cell's advance. It was four ranges written down, which left out the font's box
  drawing, arrows and punctuation, a segment a character each, and took in letters the font lacks,
  which a fallback font then drew at its own width mid run. The grid still decides width: a
  character it gives two cells, a mark, and half a surrogate pair are never in a run. A row of
  nothing but run characters is measured as a row of ASCII is, with no walk through clusters.
- An entry opens at its first change, not line 1: every path that changes what is being read goes
  through `ViewerSession.Open`, so none resets to row 0 on its own. The minimal view ("Changes
  only", `SessionState.Minimal`) is a second `DiffView` built with each entry - changes plus
  `DiffView.Context` rows either side, longer unchanged runs folded into one `RowKind.Folded` row.
  Scrolling, the scrollbar and navigation count rows of the view on screen; a selection stays in
  rows of the entry (`ViewerSession.Drag` unfolds the head's rows), so it survives switching views
  and a fold inside it copies what it stands for. Navigation is defined over where it lands a
  change - `Context` rows under the top - which is what makes previous undo next. The fold kind and
  the `m` key are additive ABI values with no `DEVIEW_VERSION` bump, as `DEVIEW_QUEUE_HEADER` was:
  a stale library draws a fold as a plain row.
- Queue tooltips are composed once in `QueueProjection`, not per head, and are **null when they
  would only repeat the row**. Labels are already the shortest distinguishing form, so the tip is
  what the label left off — path, test, frameworks, failure text. `QueueTooltipTests` snapshots the
  rule; the heads only display the string.
- Does **not** reference DiffEngine. It links `Inline/*.cs`, `Protocol/*.cs` and
  `Tray/TrayDetector.cs` as source, because DiffEngine publishes and embeds the heads and a
  reference back would be a cycle.
- Holds pending moves and deletes itself when it owns the queue, which is what happens with no
  tray installed, and every failing pair DiffEngine resolved it for, whether a tray is running or
  not.
- `TrackedWatch` is what keeps those rows honest, and only runs for a queue this process owns. An
  owned queue is otherwise push only — a socket message or a launch argument puts an entry in it
  and nothing ever revisits it — so rows described the moment they arrived and nothing after.
  `OwnerLink.ReadChanges` has always done the equivalent for a displayed queue, on the same 200ms
  cadence and the same `FileStamp` test, which is why the two are worth reading together. A pass
  that finds nothing must return the identical `SessionState`, or the open context menu closes
  five times a second. A pass looks at the entry on screen and at up to `Budget` (a hundred) of
  the others, in turn, so a queue no longer than that is looked at whole as it always was and a
  thousand pending pairs are not two thousand stats a pass; hidden, the passes are a second apart,
  as `OwnerLink`'s are. It stops short of the tray's third rule, dropping a pair whose two files
  became byte equal: that check exists because an external diff tool might have converged them,
  and here the viewer is the diff tool. They are ordinary `QueueEntryKind.Move`/`Delete` entries — the same ones an
  attached viewer draws for the tray's — so nothing about how they look or what their menu offers
  is per arrangement. Only who applies them differs: `ViewerActions.MoveFile`/`DeleteFile` here,
  a forwarded key there.
- `ViewerMode.File` — two paths on the command line, one window, no port — is reached by nothing in
  DiffEngine any more, and is kept deliberately rather than left behind. It is the blocking
  one-pair-per-invocation shape a `git difftool` style caller needs, where queue mode's second
  invocation forwards and exits and the caller races ahead; it is the only place accepting means
  copy rather than move, which is what two arbitrary files a person named deserve; and
  `Fixtures.File()` is the "one entry, no queue chrome" state around thirty test call sites are
  built on, so collapsing it would re-approve every renderer, scroll and pixel snapshot with a
  pending column those tests are not about. It costs a handful of `if`s in `ScreenBuilder`,
  `QueueProjection` and `Settle`. Do not delete it because it looks unreachable.
- Single instance by socket bind on 3493 (`DiffEngine_ViewerPort`): whoever binds owns the queue,
  and a process that fails to bind talks to the owner instead. A viewer that does not own one runs
  with `--attach`: it polls `listfull`, derives every pane from the patches that come back, and
  forwards accept and discard rather than applying them.

**The viewer protocol (`src/DiffEngine/Protocol/`):**
- `ViewerVerb`, `ViewerMessage`, `ViewerResponse`, `ViewerPayload`, `ViewerClient`, `ViewerServer`.
- Lives in DiffEngine because all three processes speak it, and any of them can be the owner. It
  was previously written twice, once per side, with tests holding the halves together; one
  implementation removes the failure mode instead of detecting it.
- Plain text, every value base64, for the same reason `InlinePatchFile` is: snapshot text contains
  quotes, braces and newlines, and the `inline` body carries an `InlinePatchFile` payload verbatim.
- A connection is one exchange, except for the library's telling sends to an owner that says it
  keeps one. An owner ends an ordinary reply with `keeps: 1`; a client that sees it opens one
  more connection with `keep: 1` and sends its settles, retires, moves and deletes down that,
  each ended by an empty line and answered the same way (`ViewerClient.TrySend(ViewerMessage)`).
  The client closes first, so a connection per settle left a port in TIME_WAIT for two minutes
  per passing inline verification: 2,576 settles left 2,576, and now leave one. Skipping settles
  instead was not safe, since one skipped for a snapshot another process queued leaves it on
  offer. An older owner never says the line and gets a connection each, an older client skips
  it, and a send that finds its connection gone falls back to the ordinary exchange. So a field
  can only ever be added as a new line. `ViewerServer.Stop` closes kept connections.
- `ViewerServer.Serve` is the accept loop with its accept handed in. Listings have a kept connection of their own, so a slow one never stands in front of a settle,
  and a listing never waits for it: with another in flight it takes a connection of its own.
  Sends that change the queue stay a connection each, since one written to an owner that had
  just gone would be sent again with nothing to say whether it was acted on. On .NET Framework
  the kept sockets have their inherit flag cleared, or a child process kept one open after the
  test host had gone. A failed accept is retried
  at once, and from the second in a row after 100 ms: with no descriptors left a failure persists,
  and the loop took a core. A send whose caller cancelled throws `OperationCanceledException` and
  records nothing about the port.
- Compiles for every DiffEngine target, so the socket calls carry `#if` branches for the
  frameworks with no cancellation overloads. `ViewerProtocolTests` runs on all of them.
- `ViewerServer`'s accept loop awaits with `ConfigureAwait(false)`, one of two places that matter
  in a repo that otherwise leaves it off. The Windows viewer starts listening on its UI thread,
  and resuming there left every connection waiting on the render loop to pump.
  `AnOwnerAnswersWhileTheThreadThatStartedItIsBusy` pins it. The other is
  `ViewerLaunchGate.LaunchAsync`, which also runs the launch on the pool: a sync `Launch` blocks
  its thread on the same gate, and on a single threaded context that is the thread the held
  gate's continuations would need.

**Native shim (`native/`), used by the Mac and Linux heads only:**
- The build and packaging of the heads is PlatformHeads' (`D:\Code\PlatformHeads`,
  github.com/SimonCropp/PlatformHeads), which BuildMonitor shares: it was worked out here and
  copied there, and fixes made here did not reach the copy. Eight pins name a tag of it: the
  `uses:` of `.github/workflows/build-native.yml`, the `GIT_TAG` in
  `native/CMakeLists.txt`, `PlatformHeads`, `PlatformHeads.Core`, `PlatformHeads.Linux` (the
  Linux tray's), `PlatformHeads.Mac` (the macOS tray's) and `PlatformHeads.WindowsForms` in
  `Directory.Packages.props`, which move together, and the `PlatformHeads` package
  in `native/swift/Package.swift`, all at 0.18.1. So is the native runtime under both heads' drawing: the C++
  one `deview.cpp` calls as `ph::` (the window, GLFW's input as it happened, which frames are
  built and drawn, the renderer, the fonts and fontconfig, and the label helpers) and the Swift
  `PlatformHeadsMac` the AppKit head imports (`HeadWindow`, `EventPump`, `TerminateGuard`,
  `NapGuard`, `KnobScroller`, `ScrollerTravel`, `WheelNotches`, `ToolTipRegions`, `StringBlob`,
  `Capture`, `Clipboard` and `WindowPlacement`, and the tray's `StatusItem`). Each was worked out here and copied to
  BuildMonitor; a fix to any of them goes there now. The workflow is its
  reusable `build-native`. Its CMake module pins raylib and Dear ImGui, carries the raylib 6.0
  option workarounds and links the library, and `native/CMakeLists.txt` names only the picture
  formats, the source file and the two libraries the viewer links beyond raylib. Its package's
  targets publish and bundle the `PlatformHead` items of `DiffEngine.csproj` (`PH0001` for a
  native head with no library, `PH0002` for an apphost that was not staged), staged in
  `obj\viewer`, where each tray head takes its RIDs' heads from by calling
  `PlatformHeadsPublish` (`TrayHead.targets`). A fix to any of that goes there, not here. To build the Linux library by
  hand, from the repository root: `docker run --rm -v "$PWD:/src" -v
  "D:/Code/PlatformHeads/native:/ph:ro" -w /src -e LIBRARY=diffengine_viewer
  "quay.io/pypa/manylinux_2_28_$(uname -m)" bash /ph/build-linux.sh`.
- `raylib` and `imgui` are fetched by CMake (`FetchContent`), pinned by tag in PlatformHeads'
  module. Deliberately not submodules: nothing in a normal `dotnet build` touches
  this folder, so a recursive clone on every checkout would serve a path almost nobody takes.
- Building it needs CMake 3.24+, a C++17 compiler and network access. Contributors do not need
  any of that, because the binaries are committed.
- `native/src/deview.cpp` is a renderer for the `Screen` model, not an ImGui binding: twelve exports
  taking one flat blittable frame description. The ABI is `native/include/deview.h`; bump
  `DEVIEW_VERSION` whenever the structs change **or a field changes meaning**. The managed side
  refuses a library whose version is not an exact match, so a bump and a binaries rebuild land
  together: change `native/`, run `build-native`, merge the PR it opens. Between the two, the
  `native` CI job — the one that loads the committed binaries — reports the mismatch, which is the
  check working. Version 12 is two things: `DeviewInput.rows` capped by the body's room, and
  `DeviewInput.unseen`, a state like the grid and not an event, which is a head saying nobody can
  see its window (hidden or minimised on Linux; ordered out, miniaturised or occluded on macOS;
  minimised on Windows, through `ViewerInput.Unseen`). `ViewerProgram.Loop` keeps its own `hidden`
  and the head's `unseen` apart and slows `OwnerLink`, `TrackedWatch` and `DocumentWatch` on either.
  Version 13 is `deview_on_display_lost`, which the Linux shim hands to PlatformHeads'
  `ph::OnDisplayLost`, and the Swift one hands to PlatformHeadsMac's `TerminateGuard` as its
  `sessionEnding`, with no bump, since the managed side already called it on every platform.
- A logoff stages an owned queue on every platform, as a clean exit does, since none reaches the
  loop's own shutdown. `ViewerProgram.SessionEnding` does it, once, touching no window, and is
  heard four ways: on Windows through `HeadForm.SessionEnding`, which saves the placement after
  it; on Linux as the X server goes, through `deview_on_display_lost`, which `NativeViewerWindow`
  takes as `ILoopHooks.SessionEnding` and from inside which Xlib then calls `exit(1)`; on macOS
  through the same callback, at a logout, restart or shutdown, from inside the present that pumped
  AppKit's quit, after which AppKit ends the process: refused, as it was, the quit cancelled the
  logout, and a quit from the Dock still is, reported as a close; and through
  SIGTERM and SIGHUP, which `ViewerProgram` holds PlatformHeads.Core's `SessionEndSignals` for,
  since .NET ends the process on either with no `finally` run. The signals do not save the
  placement, because they come on a thread of their own. A display lost inside a mutation cannot
  mark the session closing, and the queue is staged anyway. Seen working in the `ubuntu:24.04`
  container: a viewer launched with an inline payload under Xvfb, then Xvfb killed or the viewer
  sent SIGTERM, leaves the trio in the project's `obj/VerifyInline`.
- Built binaries are **committed** to `src/DiffEngineViewer.{Linux,Mac}/runtimes/{rid}/native/`, so a plain
  `dotnet build` produces a shippable package and contributors never need CMake. Regenerate them
  with the `build-native` GitHub workflow, which opens a PR.
- The Linux library is linked with `--as-needed`, and `build-native` fails a build whose `NEEDED`
  entries are outside a short list. A library recorded there has to be installed for the viewer
  to load at all, and the manylinux container's linker records every one it is handed: raylib
  passes on all of FindX11's, so the binaries built there needed `libSM` and `libICE`, which a
  stock Ubuntu lacks, where the ones built on the Ubuntu runner (whose compiler passes the flag
  itself) had not. GLFW opens the X11 extension libraries and `libGL` itself at run time, so only
  `libX11` is left of them.

**DiffEngineTray (`src/DiffEngineTray.*`):**
- Windows Forms tray application that handles pending file diffs, in two projects. `src/DiffEngineTray.Core`
  is everything that is not WinForms - `Tracker`, both inline hosts, `PiperServer`, the settings,
  `DebugReport`, `IssueLauncher`, `ProcessEx` (which reads a process's image and command line
  through kernel32 and ntdll, `/proc` on Linux, and `proc_pidpath` and `ps -ww` on macOS),
  `DiffToolLauncher` and `FileLockKiller` (the restart manager's, which compiles anywhere and runs
  only on Windows, Unix locks being advisory) - and builds on every platform, so a macOS or
  Linux head can be put on it. Showing a file in a file manager is PlatformHeads'
  `FileManager`, as it is in the viewer. `src/DiffEngineTray.Windows` is the Windows head, a `WinExe` named
  `DiffEngineTray` as the other heads are:
  `Program`, the forms, the hot keys (`KeyRegister`, `KeyName`, which parses into WinForms'
  `Keys`), the icons and the Run key. The menu is the core's `TrayMenu`: PlatformHeads'
  `TrayMenuItem`s built from what the tracker holds, an action for each by id, and tips kept beside
  the items since a Linux tray's menu cannot show one. Ids name the entry acted on by its key, so a
  click from a menu built before a change acts on that entry or on nothing. It comes in two halves,
  `Fixed` and `Tracked`. Every head shows it the same way, by `TrayTurns`: a model of both halves
  handed to the tray every tenth of a second, and a click done on the menus it was chosen from.
  The Windows head's tray is PlatformHeads.WindowsForms' `NotifyIconTray`, which makes the menu
  from the last model as it opens, and its turns run from a WinForms timer on the message loop,
  where the icon's events are raised. It used to build the tracked half itself on every open, and
  a menu can now be a turn behind the tracker, which the ids make safe. `MenuBuilder` is only
  how it looks: the options the tray is made with, the tips and the submenus' direction through
  `Style`, the font and the direction through `Theme`, and either button opening it
  (`LeftClickOpensMenu`). Hot keys are registered against the icon's window
  (`NotifyIconTray.Handle`), and its balloons are `TrayNotificationKind.Warning`. `MenuBuilderTest`
  shows the menu through `MenuTray`, which makes it as `NotifyIconTray` does with no icon in the
  notification area. What only a head
  can do (its windows, exit) is handed in as `TrayActions`, with the core's `DiffToolLauncher` for
  a move's diff tool, which brings the tool forward only on Windows and elsewhere ends it, where it
  may, and starts it again. Two seams
  cross between them. `LockedFilesPolicy.AlwaysKill` is
  the core's, and the question a locked file asks is the head's form (`LockedFilesHandler`).
  `IssueLauncher.Declined` declines in the core, which has no toolkit to ask with, and the head
  hands it `IssueQuestion`'s MessageBox first thing in Main. The core is signed and named in
  DiffEngine's `InternalsVisibleTo`, and names the head and both test projects in its own
- `src/DiffEngineTray.Linux` is the Linux head, an `Exe` named `DiffEngineTray` as the Windows
  head is, so the core's `InternalsVisibleTo` names it too. No window and no native library: its
  icon and menu are PlatformHeads.Linux's `StatusNotifierTray`, which the core's `TrayLoop` hands
  a model a tenth of a second and polls for what was chosen, since PlatformHeads answers a
  panel's `AboutToShow` itself and the layout has to be current before anyone opens the menu.
  Its one option is "Run at startup", a checked item over
  PlatformHeads' `XdgAutostart` (`TrayActions.RunAtLogin`), and the settings file is not read: the
  hot keys are Windows', and target on left and the launch limit are user environment variables,
  which .NET sets only on Windows. Purge asks its folder and its go ahead through a program the
  desktop has (PlatformHeads' `DesktopDialog`: zenity, or kdialog on KDE, and AppleScript's on the macOS head),
  as `DesktopNotification` pops a balloon, and is not on the menu where there is none. Each
  question waits on the person, so the purge runs on a thread of its own (`DesktopPurge`), and a
  file it cannot delete is counted where the Windows head asks about it. What it finds and
  deletes is the core's `VerifiedFiles`, which the Windows head's `FilePurger` uses too. The debug view is
  written beside the logs and opened (`DebugReportFile`). The icon is the Windows head's `.ico`,
  whose one picture is a 48 pixel, 32 bit bitmap and needs no decoder (`IconPixels`); the core
  embeds the Windows head's pictures for both heads off Windows (`TrayPictures`). With no
  StatusNotifierWatcher on the bus, as on a stock GNOME, it runs anyway, holding the queue and
  tracking what test runs send it, and says so once. A session ending is SIGTERM or SIGHUP,
  heard by PlatformHeads.Core's `SessionEndSignals` and handed `TraySessionEnd.For`, which the
  Windows head hands its `SessionEndWindow`. Seen working in a `dotnet/sdk:10.0` container on a
  private `dbus-daemon` with a stand-in watcher: the menu, run at startup, the debug view, exit
  and SIGTERM. Packed as `DiffEngineTray.linux-x64` and `.linux-arm64`
- `src/DiffEngineTray.Mac` is the macOS head, an `Exe` named `DiffEngineTray` too, and the Linux
  head with a status bar item for the StatusNotifierItem: PlatformHeadsMac's `StatusItem`, in a
  native library of its own, `diffengine_tray` (decision G), so a tray change never moves the
  viewer's ABI version. It is a second product of `native/swift`, built by the same `build-native`
  run, which collects it into the head's `runtimes` through PlatformHeads' `mac-libraries`, and
  committed as the viewer's is. Its ABI and its binding are PlatformHeads': the library's target,
  `Sources/Detray`, is one file that depends on `PlatformHeadsMacTray`, which SwiftPM links in,
  so the library exports `platformheads_tray.h`, and the head calls it through `PlatformHeads.Mac`
  (`MacTray` names the library to `StatusItemTray` and `StatusItemApp`). They were this repository's
  own, `detray.h` with its binding in the core, until PlatformHeads 0.14.0 took them, so BuildMonitor's
  tray could share them. `MacTrayTests`, in the core's tests, loads the committed library through
  `PlatformHeads.Mac`, checks its version and reads back a menu it was handed, with no status bar.
  The `unix` job builds it from source first, as it does the viewer's, and the `native` job loads
  the committed one and checks it is universal. AppKit is driven from the main thread only, so
  the loop is `TrayLoop.RunPumped`, on the thread `Main` starts on, with `StatusItemApp.Pump` as
  its wait; nothing in `Program.Inner` awaits before the loop returns. `StatusItemApp.Start` makes
  the app an accessory, with no Dock icon, App Nap off (`NapGuard`), and a quit `TerminateGuard`'s.
  A logout, restart or shutdown runs `TraySessionEnd.For` from inside the pump
  (`StatusItemApp.SessionEnding`) and is let through, since refusing it cancelled the logout; any
  other quit is refused and reported (`StatusItemApp.Quitting`), for the loop to end as Exit does.
  The `tray-install` job sends both kinds of quit. "Run at startup" is a
  launch agent. Packed as `DiffEngineTray.osx-x64` and `.osx-arm64`
- The tray ships as .NET 10 RID specific tool packages (decision F), by
  `src/DiffEngineTray.Core/TrayHead.targets`, which every head imports after naming its RIDs in
  `TrayRids`. `DiffEngineTray` only names a package per RID (`tools/any/any/DotnetToolSettings.xml`),
  and `dotnet tool install -g DiffEngineTray` fetches `DiffEngineTray.{rid}` beside it, so the
  command did not change. Each RID's package is its head built for that RID, with that RID's viewer
  at `viewer/{rid}` and the documents folder, with that RID's natives only, at `viewer/documents`.
  `DiffEngineTray` is packed by `src/DiffEngineTray`, a project that is that package and nothing
  else: a head's build for no RID packs nothing. The SDK packs a tool only from an `Exe`, and builds
  it though the package holds none of its output, so it has a `Program.cs` that ships nowhere. Its
  `PackTrayHeads` first builds each RID's head by the MSBuild task with `RuntimeIdentifier` added
  and nothing else, as the SDK does for a tool's own RID list: their references are then the
  instances the solution already built, restore is the solution's (`RuntimeIdentifiers` is each
  head's RIDs), and each head project is built once per output. It calls `Build`, not `Pack`,
  because with ProjectDefaults' `GeneratePackageOnBuild` a `Pack` publishes for the RID without
  building for it. `Documents.targets` collects for those RID builds too (`DocumentsInRidBuild`).
- No apphost in a RID's package (`UseAppHost` false for a RID build), which makes its tool
  settings the dotnet runner and the dll, as a portable tool's are. `dotnet tool install` then
  writes the command as an apphost of its own, a GUI one on Windows for the `WinExe`, at
  `.dotnet/tools/DiffEngineTray[.exe]`, and `Environment.ProcessPath`, which the Run key, the XDG
  autostart and the launch agent name, is that path, the same after an update. Given an apphost,
  the CLI writes a `.cmd` on Windows that starts the store's copy by a path with the version in it,
  which an update deletes, and which opens a console at login. Seen by packing and installing the
  Windows head both ways, and the Linux packages in a `dotnet/sdk:10.0` container, where the
  installed tray listened on 3492 with no session bus
- A test run finds the viewer installed with the tray by `FallbackViewerDirectories`. .NET 10
  installs a RID specific tool beside the package it was asked for as
  `.store/diffenginetray/{version}/diffenginetray.{rid}/{version}/tools/{tfm}/{rid}/` (seen by
  packing and installing one), so the viewer is in `viewer/{rid}` inside that, still in a folder
  of its RID's name, which `TrayViewerDirectory` hands on. On Windows the old portable package's
  `tools/*/any/viewer/{rid}` is looked in second, for a tray installed up to 20.8.2 and not since
  updated
- CI's `tray-install` job installs the tray from the `windows` job's packages on Windows, Linux
  and macOS, from a source of those alone, checks the viewer and documents folder are where the
  lookups expect and (on Windows) that the command is a GUI apphost, then starts it and waits for
  it to listen on 3492. On macOS it then sends the tray the quit Apple events macOS sends
  (`.github/scripts/send-quit.swift`, by pid): an ordinary one, which has to be answered -128 and
  end the tray by its own loop, and a logout's, `kAEQuitReason` set to `kAELogOut`, which must
  not be answered -128, the refusal that cancels a logout. Both have to end the tray with status
  0 and its version marker gone. CI cannot log out, so this is the nearest to one it has.
  `publish` waits for it
- Update is PlatformHeads' `ToolUpdate` on every head, through the core's `TrayUpdate`, which
  finds the shim from where the tray runs (`ToolUpdate.ShimFor`, null for a build's output) and
  keeps the outcome beside the settings, out of the store the update replaces. A shell waits for
  the tray to exit, runs `dotnet tool update DiffEngineTray --tool-path {the shim's folder}
  --prerelease` with the dotnet the tray runs on, and starts the shim; the tray it starts says how
  that went once (`TrayUpdate.Report`), after the single instance lock, as a balloon on Windows
  and a desktop notification elsewhere. The Windows head keeps it on the options window's button,
  which says so when there is no installed tool rather than going grey, since the form's pictures
  are snapshot tested; the others put it on the menu (`TrayActions.Update`). It was a Windows
  PowerShell line that did not wait for the tray and updated the global install whichever tray
  asked. On Windows the shell stops what runs from the store first, which includes a viewer the
  tray started, and one that owns the queue would go without staging it. So the tray, once the
  shell has started, finds who listens on the viewer port (`ListenerTable.Owner`, the process id
  out of the same row), and if that process runs from somewhere the update stops
  (PlatformHeads' `ToolUpdate.WindowsScriptStops`) sends it `Quit`, which an owning viewer takes as exiting whatever a tray
  says, and waits for it to go (`TrayUpdate.CloseOwningViewer`). Seen in a `dotnet/sdk:10.0`
  container on a private `dbus-daemon` with a stand-in watcher: Update chosen from the menu, the
  tray gone, the install moved from one version to the next, and the new tray registered,
  listening and logging what the update said
- A servicing update deletes the runtime folder the tray started on, and the process lives on unable to load anything it had not: on Windows the icon went and every move failed to load `System.Diagnostics.Process`, while the mutex kept a new tray out. Every head starts PlatformHeads' `RuntimeWatch` through the core's `TrayRuntime`, which logs what it says: once a framework folder the tray loaded from has gone with another of its major beside it, a shell waits for the tray to exit and starts `Environment.ProcessPath` again, and the tray exits as Exit does. A fix to it goes to PlatformHeads. Not for a tray run as `dotnet DiffEngineTray.dll`
- The core's tests are `DiffEngineTray.Core.Tests` (net11.0), which runs in the unix CI job as
  well as on Windows. What the menu says and does is `TrayMenuTests` there, as text.
  `DiffEngineTray.Tests` keeps what needs the head: how the menu is drawn, the forms, the
  hot keys, `LockedFilesHandler` and `TrayViewerSyncTest`. The helpers both
  use (`RecordingTracker`, `FakeViewer`, `FileLockUtils` and the rest) live with the core's tests
  and are linked into the head's. A diff tool is stood in for by `StandInTool`, Windows
  PowerShell or bash started with the received file on its command line, so the process tests
  run on every platform. What stays Windows only is marked `[RunOn(OS.Windows)]` with
  the reason in its summary, and is of three kinds: the handle `ProcessEx` holds and
  `FileLockKiller`, a lock held
  by a Windows PowerShell process, and Windows' file semantics, under which a file open with no
  sharing or marked read-only cannot be moved over or deleted. On Unix a rename or an unlink
  takes no notice of either. Test data is written as the platform roots a path
  (`OwnedInlineHostTest.Repo`): a Windows path read on Linux is one file name of the whole
  string, so every entry had the same name, and a viewer at `C:\tools\DiffEngineViewer.exe` was
  not the viewer. `DebugReportTests` writes `{Directory}\` for the separator on every platform,
  so one snapshot holds for all of them
- `PiperServer` - TCP server (localhost, 3492) receiving move/delete payloads from DiffEngine.
  Deliberately a second listener beside the viewer protocol, not debt: its format is frozen
  (every stable DiffEngine embeds PiperClient, pinned in test projects while the tray updates
  independently), and the ports answer different questions — 3492 "a tray is here", 3493 "the
  queue owner is here", which is sometimes a viewer. Merging them breaks the late-starting-tray
  case. Full rationale on the PiperServer class doc.
- `Tracker` - Manages pending file moves and deletes with concurrent dictionaries
- `OwnedInlineHost` / `RemoteInlineHost` - The tray binds 3493 at startup and holds the inline
  queue when it wins, which it usually does because it starts at login. A viewer that got there
  first keeps the queue for as long as it runs, and the tray drives it remotely instead. Decided
  once, never transferred, so handover is not something that has to work.
- Either host runs the same `InlineQueue` from DiffEngine, so the two cannot differ on what
  accepting or settling means. Owning it means accepting runs on a listener thread rather than on
  a render loop, which is where `InlineApplier`'s ten second mutex wait used to sit.
- Which arrangement is live decides *which process applies an accept*, so both are pinned by
  `TrayViewerSyncTest` — a real tray and a real `SessionState` over a real socket, asserting that
  an accept, discard, sweep or settle from either surface leaves the other showing the same thing.
  It sits in DiffEngineTray.Tests because that is the only project that can reference both halves
  (the viewer aliased, since it links DiffEngine's sources and so declares the same type names).
  The wire carries `ok` and a message, not an apply status, so `RemoteInlineHost` decides applied
  versus failed by re-reading the listing: an owner keeps a failed entry pending, and taking `ok`
  at face value used to report it as accepted while the viewer was still showing it.
- A viewer that owns the queue answers about the tray's snapshots and about its **own** pending
  files. Moves and deletes go to the tray when one is running and to the queue owner when one is
  not (`PendingFiles`), because the alternative was that with no tray they went nowhere at all —
  the send was skipped and the file was pending in nothing. A tray that owns the queue answers
  those verbs too, routing them into the same tracked files the piper port fills, which is
  load bearing rather than defensive: `DiffEngineTray.IsRunning` is cached at type init, so a test
  process that started before the tray addresses the queue owner for the rest of its life.
- A delete starts a viewer when nothing owns the queue; a move does not. A move already has a
  window — the diff tool DiffRunner just launched for that pair — and a delete has no second file
  to compare against, so no tool ever opens for it. `--delete <file>` is the launch, the path on
  the command line.
- Every launch from a test host inherits nothing of it (`ViewerLauncher.StartInfo`): ShellExecute
  on Windows, and all three standard streams redirected and closed elsewhere. A viewer holding
  the pipe `dotnet test` reads the host's output from kept the run from returning until its
  window closed. That is why an inline patch goes in a file rather than on stdin, which a
  ShellExecute launch cannot redirect, and why the Windows head is a `WinExe`: ShellExecute gives
  a console executable a console window. The viewer also starts in its own folder, since a child
  that inherits the host's working directory keeps that directory from being deleted for as long
  as it runs. The third party tools declared `UseShellExecute: false` are started on Windows by
  `WindowsProcess.StartInheritingNothing`, a `CreateProcess` with handle inheritance off and no
  console, rather than through ShellExecute: asked for hidden, ShellExecute also hides the own
  window of a console program that opens one, and nothing in the file says which kind it is.
- `ViewerLaunchGate` is handed the process it started. One that has exited with a failure before
  anything held the queue is `Failed`, so the caller stages; it used to be waited on for the whole
  of `BindWait` and reported as launched, and an inline snapshot was then in no queue and not
  staged either. A clean exit is left to the wait, since a viewer that hands its work to an owner
  exits with zero. A viewer that could not show its patch and staged everything it held exits 5
  (`ViewerExit.Staged`): the gate reports `Staged`, `AddInlineAsync` answers
  `InlineResult.Staged`, and the caller stages nothing, where both used to stage a trio. It is a
  failure to any older library and never returned by an older viewer, so `ViewerContract` asks
  nothing for it, and a viewer started for a delete or a pair never says it. `ViewerContract` is the other half: resolution passes over a copy older than
  20.5.0, which exits on `--payload`, when a newer one is further down the search order.
- Unless that diff tool is the viewer, which is the `Diff` verb and `--diff <received> <target>`.
  Then the premise above is false — there is no window for the pair yet — so it is tracked exactly
  as a move and a window is raised over the entry, and `DiffRunner` skips the whole process per
  pair path: nothing to find already showing it, no window to replace, and no process for the
  tray to kill on accept. `MaxInstance` still applies, but charged by `ViewerLaunchGate` rather
  than by `DiffRunner`, and only on a viewer that has to be started: handing a pair to one already
  on screen opens no window and spends nothing, so the caller cannot be the one to ask. `DiffRunner.Kill` sends `Settle` for the
  move key rather than killing anything, since the row is drawn in a window shared with every other
  pending pair. That is what makes ten failing image snapshots one window instead of ten, and it is
  only available to the viewer because no other tool can be told to drop one pair.
- An arrival raises the window but does not take the selection: the first of a run is the one on
  screen, and the rest join the queue behind it. So `Diff` and an inline `Enqueue` raise with no
  key, on both owners, and the tray route's `Focus` is marked `ViewerMessage.Arrived`, which an
  owner answers the same way (an older one reads past the body and selects, as before). It matters
  beyond tidiness because `DocumentWatch` draws whatever is on screen: following each arrival in
  drew every document of a run as it landed. A plain `Focus` still selects, since that is the tray
  menu or an editor asking for that entry, and an arrival into an empty queue is on screen anyway.
- The catch that shape creates: every inline transition rebuilds its half of the queue from
  `InlineQueue`, so `ViewerSession.Rebuild` carries the tracked entries across it. Without that,
  accepting one snapshot silently drops the files pending beside it. `Sync` is the one caller that
  must not, since it is replacing them with what the owner just reported.
- `DebugReport` / `DebugForm` - the menu's "Debug view": every field of every tracked move, delete
  and snapshot as text, plus the queued patches when this tray owns the queue. The report is a
  string so it can be copied into an issue and snapshot tested without rendering a window.
- A delete can be the last copy of a snapshot, so the tracker is careful about which it carries
  out. `AddMove` withdraws a tracked delete of its target, as `SettleDelete` would have. An
  accept-all lists its deletes as it begins and carries out only those
  (`ITrackedFiles.AcceptAll(deleteKeys, ...)`), leaves one whose file a move in the same sweep
  wrote or still awaits (`WrittenOrAwaited`), and holds them all when the queue's owner could not
  be asked: `IInlineHost.TryList` tells an owner that did not answer from there being none, the
  second being what `ViewerClient.FoundUnowned` is for.
- `Program.Main` is a synchronous `[STAThread]` method that blocks on `Inner`. An attribute on an
  `async Task Main` lands on a method the runtime does not start, and the thread came up MTA.
- `SessionEndWindow`, PlatformHeads.WindowsForms', is a hidden top level window that hears
  `WM_ENDSESSION`, which neither the notify icon nor a message filter does. So are
  `NotifyIconTray`, and `MenuOnOpening` under it, which builds the menu's items on every open and
  disposes them at the next, and `IssueLink` and `LinkOpener` under `IssueLauncher` and
  `LinkLauncher`: BuildMonitor's tray shares them, and a fix to any of them goes there. An owning tray stages its queue from inside the message
  (`OwnedInlineHost.SessionEnding`) and refuses patches from then on, because a logoff never comes
  back through `Application.Run()`.
- A move that arrives for a tracked pair with no tool keeps the tool it was tracked with
  (`Tracker.Retarget`): one over the viewer port carries two paths and nothing else.
- A move's process id is believed only when the image it names has the file name of the
  payload's `Exe` (`ProcessEx.TryGetTool`): a library from before `ProcessCleanup.StillRunning`
  can send an id that has since been reused, and the tray would kill whatever holds it. A tool
  started through a `.cmd`, or one whose image cannot be read, is tracked with no process. A
  move lets go of its process wherever it leaves for good (`Tracker.Release`). The image alone
  does not rule out another copy of the same tool holding a reused id, so the process's command
  line has to name the received file as well (`ProcessEx.WasStartedFor`): every definition
  passes that path as it was given. A tool started through a script, or one that hands over to
  another process and exits, cannot be tracked from here at all. On Windows the handle
  `ProcessEx.TryGet` holds keeps the id from being handed out again. Elsewhere nothing does, so
  both questions are asked again before a tracked tool is ended, on accept and on "Open diff
  tool" (`ProcessEx.StillTheTool`): a move outlives its tool, and its id can be anything's by
  then. Whether a move is open (`TrackedMove.IsOpen`) is not asked again: "Accept all open" is a
  hot key, which only Windows has.
- A move that writes a file marks the delete pending on it (`TrackedDelete.Written`), however
  the move was accepted, and no accept-all carries a marked delete out until it is raised again
  over a file written since (`TrackedDelete.WrittenAs`, `QueueEntry.WrittenAs`): raised over the
  file as the move left it, it stays held, since a process that decided before the move sends
  the same message. Accepting it on its own still does. A move counts as still to write its file
  from before it leaves `moves` until it lands (`Tracker.accepting`), so a listing taken mid
  accept holds its delete. A held delete's row leads with `~` in its label and is handed to the
  heads with no status, so none draws it as a failure (`QueueProjection.HeldMark`,
  `QueueEntry.Held`), and the tray's menu marks it `~` where a failure is `!`. `Tracker.HeldReason` is what the menu and the debug
  view show, and it rides a full listing as a `held: key|reason` line of its own
  (`ViewerResponseDelete.Held`), since the `delete` line is parsed by field count and an older
  reader skips a line it does not know. An attached viewer shows it as the entry's status and
  leaves held deletes out of "Accept all in" a group (`OwnerLink.AcceptGroup`), and the wire's
  accept-all answer ends with `Tracker.DeletesKept`. An owning viewer goes by the same rules for
  its own files: a move arriving withdraws the delete on its target (`EnqueueTracked`), a move
  carried out marks it (`QueueEntry.Written`), a batch keeps a marked or awaited delete
  (`ViewerSession.HeldReason`), a single accept still deletes, and `TrackedEntry.DeleteAgain`
  carries the mark across the watch's re-read. "Discard (n)" runs wholly on a worker. A scan that fails three times running is one
  balloon for the run. Every Windows tray keeps the `SessionEndWindow` now, and
  `TraySessionEnd.For` stages the queue where it is held here and then removes the version marker.
- `ITrackedFiles.Version` is what `ListingTag` asks about the tracked files: the identity of the
  tracked objects, so `TrackedMove` and `TrackedDelete` must stay immutable in everything a
  listing carries. `TrackedDelete.Written` is the exception, and its changes are counted into the
  version as the restores are. The scan removes a move by key and value, so one staged again since it looked
  is left. `Tracker.Clear` hands the queue's discard to a worker, as a single discard does. A hot
  key's action is caught in `KeyRegister`, because a throw from a message filter comes out of
  `Application.Run()`.
- Allows accepting/discarding diffs from system tray

**Source and derived files (`DiffRunner.LaunchDerived`, `QueueProjection.Derivation`):**
- A snapshot library that splits a document into files (Verify's converters: a png and the text
  of each page, a csv per sheet) says so. A derived pending file names its **source** by the
  source's received path: one level, only while the source is itself pending, and the caller
  launches the source first. Not "group", which here already means solution.
- The marker is additive on all three wires and is only ever relayed. `source:` on a `move`,
  `diff` or `delete` request (`ViewerMessage.Source`); a `derived: key|source key` line of its
  own on a listing (`ViewerResponseMove.SourceKey`), as `held:` is and for its reason; and a
  trailing `"Source"` on the piper's Move and Delete payloads, which are byte for byte what they
  were without it. A new payload `Type` would be dropped whole by an older tray, where a property
  it does not know is skipped and the file still tracked. `IQueueOwner.TrackMove` and
  `TrackDelete` take the source as a required argument, so no owner can leave it out.
- The policy is the library's and has one condition, `PendingFiles.Draws`: the tool resolved for
  the source is the viewer, the source is a document, and that copy reads documents
  (`ViewerDocuments.ReadBy`). Then `InnerLaunch` tracks the derived pair and answers
  `AlreadyRunningAndSupportsRefresh` before a tool is resolved for it: no window, nothing against
  `MaxInstance`, and no empty target written for a tool that would have required one. In every
  other case the launch is the one it always was, with the source said to whatever tracks the
  pair. That is what keeps the other diff tools working, and why the tray decides none of it.
  `PendingFiles.AddDerived` gives a tray the viewer's exe and `RelaunchFor` arguments, so the
  file counts as open and "Accept all open" takes it. Nobody to take it falls through to the
  ordinary launch.
- The tray stores and relays (`TrackedMove.Source`, `TrackedDelete.Source`), and its menu is
  unchanged. A source changing makes a new tracked object, since `ITrackedFiles.Version` is their
  identity. `Tracker.UntrackDerivedFrom` drops the derived moves of a settled document whose
  received files have gone, which would otherwise be ordinary rows until the next scan.
- The fold is the viewer's and is a view (`QueueProjection.Derivation`): D sits beneath S when
  `D.SourceKey == S.Key`, S is a move naming no source of its own, `S.IsDocument`, and the two
  share a solution. Anything else is an ordinary row, which is the degrade for an older owner, a
  document accepted on its own, and a viewer with no documents folder. `Order` puts attached
  entries straight after their source, `Walk` gives them a slot only while the source's key is in
  `SessionState.Unfolded`, and the selection never rests on an entry with no row (`Seen`). Labels
  only, so no head and no ABI changed: the menu's Expand and Collapse, and a click on the row of
  the document already selected (`ViewerProgram.ClickEntry`).
- A window's accept or discard of a document with files beneath it is a batch over them all
  (`ViewerSession.BeginAcceptWithDerived`, `AcceptBatch.Cascade`), the document last
  (`FilesInBatchOrder`): taken first it left its files behind as ordinary rows, one frame each.
  The batch's rules stand, so a file that fails is kept and counted. An accept by key over the
  wire is still one entry, as asked; an attached viewer sends the derived files as a group accept
  and then the document (`ViewerProgram.DispatchWithDerived`).

**Packaging.Tests (`src/Packaging.Tests/`):**
- Opens each `.nupkg` a Release build drops in `nugets` and snapshots its entry list, plus a few
  invariants a snapshot states poorly: an apphost with no assembly beside it, a viewer file outside
  a tray package's viewer folder or for another RID, an incomplete bundled head, a documents
  folder in DiffEngine's bundle, a documents folder whose `deps.json` names a native it does not
  carry, a tray package `DiffEngineTray` does not name (or one it names that was not packed), and
  a tray package that is not on the dotnet runner.
- Exists because package content is assembled by several unrelated MSBuild mechanisms and nothing
  else asserts the result. The failure mode it was written for is stale build output: `PackAsTool`
  packages the publish directory wholesale, and MSBuild never removes a file that stopped being
  produced, so anything a discarded experiment left in `bin` keeps shipping.
- Windows only, and skipped entirely when no packages were produced, which is every Debug build.

### Adding a New Diff Tool

1. Add enum value to `DiffTool.cs`
2. Create implementation in `src/DiffEngine/Implementation/` following existing patterns (see `BeyondCompare.cs`)
3. Register in `Definitions.cs` collection
4. The `Definition` record specifies:
   - Executable name and search paths per OS (`OsSupport`)
   - Argument builders for temp/target file positioning
   - Binary file extensions supported
   - Whether tool supports auto-refresh, is MDI, requires target file to exist

### Key Patterns

- Tool discovery uses wildcard path matching (`WildcardFileFinder`) to find executables in common install locations. A wildcard whose matches are all version-named folders takes the highest version; anything else takes the most recently written
- Inside WSL, which `BuildServerDetector.IsWsl` reports and `Detected` does not count as a build server, a tool with no copy in the distribution is resolved from its Windows definition and started through WSL's interop (`Wsl/`: `WslInterop`, `WslHost`, `WslPaths`; `OsSettingsResolver.TryFindOnHost`). The host's variables come from one `cmd.exe /u /c set`, its drives from `/proc/mounts` and the name of the distribution's share from one `wslpath -w /`. Paths are translated in process, not by `wslpath` per path, because `ResolvedTool.GetArguments` runs for every failing pair, opened or not. A program on the host's PATH is found from one listing of each host directory on it (`WslHost.TryFindOnPath`), a stat on a Windows drive from inside WSL being most of a millisecond. What this side holds for such a tool is WSL's `/init` standing in for it: `ps` lists it as `/init <exe> <exe> <args>` (`WslInterop.StripProxy`), ending it does not close a windowed tool, and it ends with the terminal session while the window stays. So `ResolvedTool.CanKill` is false, which is what anyone handed the process id is told, and the library closes the tool itself on the host: `WslInterop.Kill` has Windows PowerShell end the processes of the tool's image whose command line names both files. That is a third of a second on a machine that has run PowerShell lately and several on one that has not, so it is only asked once the stand-in is found by its command, and it is given thirty seconds rather than the five the host's description gets: a build agent under WSL 1 took longer than five, and the tool was left open. A tool whose session has gone is neither refreshed nor closed. `WslKillScriptTests` runs the script on Windows, where it can be run. It is started with all three streams redirected and closed (`WslInterop.Start`), or it would hold the pipe `dotnet test` reads. Not offered: the viewer (the host's loopback is not the distribution's under WSL's default networking), a Windows executable that is a `.cmd`, and Vim and Neovim. `DiffEngine_WslWindowsTools=false` turns it off. Most of it is tested with no WSL: `WslHostTests` stand a temp directory in for the drive. What only a distribution can answer is `WslLiveTests`, skipped anywhere `WSL_DISTRO_NAME` is not set: the host read, a file opened by a Windows program through its translated path, and a stand-in tool started, found in `ps` and ended on the host. The `wsl` job in `build.yml` runs it under WSL 1 and 2 (`Vampire/setup-wsl` on a Windows runner), from the tests as built on the runner, so only the .NET runtime is installed inside and no other test class can be run there. Its stand-in is one process, Windows PowerShell: WSL's `/init` for a `cmd.exe` stays until the last program that `cmd.exe` started has gone. Real tools were run by hand in an Ubuntu distribution under WSL 2: Beyond Compare, WinMerge and P4Merge
- Tool order can be customized via `DiffEngine_ToolOrder` environment variable
- `DisabledChecker` respects `DiffEngine_Disabled` env var
- `ViewerClient` remembers a port found unowned for ten minutes (`RecheckUnownedAfter`), and the library's telling sends - settle, retire, move, delete, the first inline or diff send - skip the connect while that stands. A refused loopback connection costs two seconds on Windows (firewall stealth mode drops the reset), and a green run settles once per inline verification, which was six minutes for a class of 188 inline tests. Probes (`IsOwned`), the hosts and `InlineQueueClient` always ask and correct the memory; so does `SettleAppliedInline`, being one send per accept. Asking, on Windows, is the operating system's listener table first (`ListenerTable`, shared with `PiperClient` and the tray's `RemoteInlineHost`): no listener on the port means nobody to connect to, said without the two seconds, and a listener or a table that cannot be read leaves the connect to answer. So the first telling send of a test process, the launch gate's probe and each of its polls no longer wait to be refused. By port alone, whichever address, since the table is only believed when it says nobody is there. Not for a port that accepted a connection in the last second (`TrustOwnerFor`), because reading the table is reading every connection the machine has, and a run of settles to a live owner would pay more for each than the connect costs. The table is Windows' listeners alone, by `GetExtendedTcpTable` (`ListenerTable.Listeners`), falling back to .NET's list of every connection where that call is not there: 0.32 ms beside 3,000 connections where it was 13. That list is also wrong on Windows 10.0.26300, which gives a listening socket's row a state of 0 (netstat shows it as CLOSED), so .NET reads it as Unknown and leaves every app's listener out of `GetActiveTcpListeners`: `RemoteInlineHost`, which asked that, found no viewer holding the queue and showed an empty one, failing sixteen tray core tests on that build only. What the table found empty is asked about again after a second (`RecheckUnlistedAfter`), so a tray started after a test process is found; the ten minutes is only for what a connect found. And only a refusal or an unanswered connect is remembered as nobody being there (`NobodyThere`). A viewer launch that failed gives its `MaxInstance` slot back
- Whether a tray is running is `TrayDetector`, which `DiffEngineTray.IsRunning` reads once at type init and the viewer asks live, to hide its window on close when a tray could show it again. On Windows it is the tray's named mutex, local to the login session as the tray is. Off Windows it is a listener on the piper port in the listener table (`ListenerTable.IsListed`, which takes a table that cannot be read as no tray, since nothing shows a hidden viewer again when there was none). .NET keeps a named mutex there in a file under a directory per session id, so a tray started at login and tests started from a terminal or an IDE never saw each other's; given a `Global\` name, net8 and net10 each saw only a holder on their own runtime, and a test process can run on any of them. Both were seen in a `dotnet/sdk:10.0` container with the holder under `setsid`, and so was the fix: a listener on 3492 in another session found from net8 and net10
- `TrayDisabledChecker` respects `DiffEngine_TrayDisabled` env var, behind `DiffRunner.TrayDisabled`. Separate from `Disabled` because tracking a pending move is separate from launching a tool: every exit of `InnerLaunch`, `Disabled` included, still calls `AddMove`. `PendingFiles.TrayAvailable` is the single gate
- Tests use TUnit and Verify for snapshot testing
- The three WinForms test and benchmark hosts set `UnhandledExceptionMode.ThrowException` from a module initializer with `threadScope: false`. The one argument overload covers only the thread that calls it, which leaves every test thread showing WinForms' dialog on the desktop of whoever is running the tests, and waiting for a click. Never run a test that throws inside a window message in a build without it. `DiffEngineTray.Tests` also declines the tray's "open an issue" box (`IssueLauncher.Declined`) and records what was asked in `ModuleInitializer.IssuesAsked`. A form shown the ordinary way is the foreground window even parked off screen, and takes the keyboard of whoever is at the machine, so a test that posts input shows its form without activating it (`ViewerForm.Parked`, `ParkedForm`) and says what modifiers its thread holds (`ThreadKeys`). A test whose subject is activation, or a maximised or minimised window, cannot be parked: WinForms changes window state by calls that activate, and `Raise` ends in `Activate`. Those run their windows inside `UnseenDesktop.Run`, on a desktop of the process's own that is neither drawn nor given input, and on a thread of its own, since a test's STA thread could not be moved to it. A tray test that needs a menu's `Opening` shows it with `TopLevel` false (`MenuBuilderTest.Open`), as Verify.WinForms does, and a drop down is a second window that needs the same. No test registers a hot key with Windows or touches the machine's tray version marker: `KeyRegister` is handed a stand-in desktop and `TrayVersionFile` has internal overloads that take the path
- CI's runners have two to four cores. A test must not block pool threads while something in its own process needs the pool to answer it, nor assert that something happened inside a fixed short wait: `DOTNET_PROCESSOR_COUNT=2` shows both locally
- `MachineSettings.Ignore` clears `DiffEngine_Disabled`, so a snapshot test that is expected to fail is run with a build server variable such as `TEAMCITY_VERSION` set, or Verify tells the real tray about it
- `ps` is asked with `-ww`: procps lets an exported `COLUMNS` cut every command line `ProcessCleanup` reads
- The native pixel snapshots (`PixelTests`) are opt in through `DIFFENGINE_VIEWER_PIXEL_TESTS`, which `MachineSettings.Ignore` has to leave alone: it clears every `DiffEngine_*` variable without regard to case, and clearing that one skipped them on the CI job that sets it, silently, for as long as nobody looked. Every call into the shim goes through one thread (`OnShimThread`), because on Linux the window's GL context belongs to the thread that made it and each test starts on whichever pool thread picks it up. The Linux baselines reproduce in an `ubuntu:24.04` container set up as the `unix` job in `build.yml` is - the shim built from source, Xvfb, llvmpipe - which is also the only way to run the C++ at all from Windows
