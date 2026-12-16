
## Non-MDI tools

Non-MDI tools are preferred since it allows [DiffEngineTray](tray.md) to track and close diffs.


### [BeyondCompare](https://www.scootersoftware.com)

  * Cost: Paid
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_BeyondCompare`
  * Supported binaries: .7z, .bcpkg, .bin, .bmp, .bz, .bz2, .cab, .chm, .deb, .ear, .gif, .gz, .ico, .img, .iso, .jar, .jpeg, .jpg, .kmz, .nupkg, .pdf, .png, .rar, .rpm, .rtf, .svg, .swm, .tar, .tbz, .tbz2, .tgz, .tif, .tiff, .war, .webp, .wim, .xlsx, .xz, .zip, .zipx

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise BeyondCompare over other tools.

```
DiffTools.UseOrder(DiffTool.BeyondCompare);
```

#### Notes:

 * [Command line reference](https://www.scootersoftware.com/v4help/index.html?command_line_reference.html)
 * Enable [Automatically reload unless changes will be discarded](https://www.scootersoftware.com/v4help/optionstweak.html) in `Tools > Options > Tweaks > File Operations`.
 * For `.kmz`, and `.nupkg`, Beyond Compare needs to be configured to treat them as zip.
   `Tools > Options > Archive Types`. Scroll down to Zip, then add extra extension to the semicolon delimited list.

#### Windows settings:

  * Example target on left arguments:
   ```
   /solo /rightreadonly /nobackups "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   /solo /leftreadonly /nobackups "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Beyond Compare *\BCompare.exe`
    * `%ProgramW6432%\Beyond Compare *\BCompare.exe`
    * `%ProgramFiles(x86)%\Beyond Compare *\BCompare.exe`
    * `%LOCALAPPDATA%\Programs\Beyond Compare *\BCompare.exe`
    * `%PATH%BCompare.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   -solo -rightreadonly -nobackups "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -solo -leftreadonly -nobackups "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/Beyond Compare.app/Contents/MacOS/bcomp`
    * `%PATH%bcomp`

#### Linux settings:

  * Example target on left arguments:
   ```
   -solo -rightreadonly -nobackups "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -solo -leftreadonly -nobackups "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/usr/bin/bcompare`
    * `%PATH%bcompare`

### [DeltaWalker](https://www.deltawalker.com/)

  * Cost: Paid
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_DeltaWalker`
  * Supported binaries: .bmp, .bz2, .doc, .docx, .ear, .gif, .gz, .htm, .html, .ico, .j2k, .jar, .jp2, .jpg, .pbm, .pct, .pdf, .pgm, .pic, .pict, .png, .pnm, .ppm, .ppt, .psd, .rtf, .svg, .tar, .tbz2, .tgz, .tif, .xls, .xlsx, .zip

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise DeltaWalker over other tools.

```
DiffTools.UseOrder(DiffTool.DeltaWalker);
```

#### Notes:

 * [Command line usage](https://www.deltawalker.com/integrate/command-line)

#### Windows settings:

  * Example target on left arguments:
   ```
   -mi "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -mi "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Deltopia\DeltaWalker\DeltaWalker.exe`
    * `%ProgramW6432%\Deltopia\DeltaWalker\DeltaWalker.exe`
    * `%ProgramFiles(x86)%\Deltopia\DeltaWalker\DeltaWalker.exe`
    * `%PATH%DeltaWalker.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   -mi "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -mi "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/DeltaWalker.app/Contents/MacOS/DeltaWalker`
    * `%PATH%DeltaWalker`

### [DiffEngineViewer](https://github.com/VerifyTests/DiffEngine)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: False
  * Create no window: True
  * Environment variable for custom install location: `DiffEngine_DiffEngineViewer`
  * Supported binaries: .bmp, .gif, .ico, .jpeg, .jpg, .png, .webp

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise DiffEngineViewer over other tools.

```
DiffTools.UseOrder(DiffTool.DiffEngineViewer);
```

#### Notes:

 * The one tool DiffEngine does not open per pair. Every failing pair joins one
   window, so the auto-refresh and MDI table above does not describe it: nothing
   is relaunched, nothing is killed, and a test that starts passing has its entry
   dropped instead
 * Bundled inside the DiffEngine package, so it needs no install
 * Also available standalone as `DiffEngineViewer.Windows`, `.Mac` or `.Linux`
 * Renders natively per platform: WinForms on Windows, AppKit and Core Text on
   macOS, Dear ImGui through raylib on Linux
 * Compares images by format, dimensions and content, and draws them, with
   whichever formats each platform's own decoder reads
 * The standalone tool and the copy installed with DiffEngineTray also read PDF,
   docx, xlsx and pptx files - as text, as pages drawn, or both - and draw SVGs
   and maps (GeoJSON, TopoJSON, KML, KMZ, GPX, WKT, WKB, FlatGeobuf and
   GeoParquet) beside their text. Offered for those files only when the copy found
   is one of these, never the bundled one, which stays small

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%USERPROFILE%\.dotnet\tools\DiffEngineViewer.exe`
    * `%USERPROFILE%\.dotnet\tools\.store\diffenginetray\*\diffenginetray.win-x64\*\tools\*\win-x64\viewer\win-x64\DiffEngineViewer.exe`
    * `%USERPROFILE%\.dotnet\tools\.store\diffenginetray\*\diffenginetray\*\tools\*\any\viewer\win-x64\DiffEngineViewer.exe`
    * `%NUGET_PACKAGES%\diffengine\{version}\tools\viewer\win-x64\DiffEngineViewer.exe`
    * `%NUGET_PACKAGES%\diffengine\*\tools\viewer\win-x64\DiffEngineViewer.exe`
    * `%USERPROFILE%\.nuget\packages\diffengine\{version}\tools\viewer\win-x64\DiffEngineViewer.exe`
    * `%USERPROFILE%\.nuget\packages\diffengine\*\tools\viewer\win-x64\DiffEngineViewer.exe`
    * `%PATH%DiffEngineViewer.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%HOME%/.dotnet/tools/DiffEngineViewer`
    * `%HOME%/.dotnet/tools/.store/diffenginetray/*/diffenginetray.osx-x64/*/tools/*/osx-x64/viewer/osx-x64/DiffEngineViewer`
    * `%NUGET_PACKAGES%/diffengine/{version}/tools/viewer/osx-x64/DiffEngineViewer`
    * `%NUGET_PACKAGES%/diffengine/*/tools/viewer/osx-x64/DiffEngineViewer`
    * `%HOME%/.nuget/packages/diffengine/{version}/tools/viewer/osx-x64/DiffEngineViewer`
    * `%HOME%/.nuget/packages/diffengine/*/tools/viewer/osx-x64/DiffEngineViewer`
    * `%PATH%DiffEngineViewer`

#### Linux settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%HOME%/.dotnet/tools/DiffEngineViewer`
    * `%HOME%/.dotnet/tools/.store/diffenginetray/*/diffenginetray.linux-x64/*/tools/*/linux-x64/viewer/linux-x64/DiffEngineViewer`
    * `%NUGET_PACKAGES%/diffengine/{version}/tools/viewer/linux-x64/DiffEngineViewer`
    * `%NUGET_PACKAGES%/diffengine/*/tools/viewer/linux-x64/DiffEngineViewer`
    * `%HOME%/.nuget/packages/diffengine/{version}/tools/viewer/linux-x64/DiffEngineViewer`
    * `%HOME%/.nuget/packages/diffengine/*/tools/viewer/linux-x64/DiffEngineViewer`
    * `%PATH%DiffEngineViewer`

### [Diffinity](https://truehumandesign.se/s_diffinity.php)

  * Cost: Free with option to donate
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Diffinity`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Diffinity over other tools.

```
DiffTools.UseOrder(DiffTool.Diffinity);
```

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt" -forceNewInstance
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt" -forceNewInstance
   ```
  * Scanned paths:
    * `%ProgramFiles%\Diffinity\Diffinity.exe`
    * `%ProgramW6432%\Diffinity\Diffinity.exe`
    * `%ProgramFiles(x86)%\Diffinity\Diffinity.exe`
    * `%PATH%Diffinity.exe`

### [Diffoniq](https://diffoniq.com)

  * Cost: Paid
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Diffoniq`
  * Supported binaries: .7z, .bmp, .docx, .epub, .gif, .jpeg, .jpg, .odt, .png, .pptx, .tif, .tiff, .webp, .xlsx, .zip

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Diffoniq over other tools.

```
DiffTools.UseOrder(DiffTool.Diffoniq);
```

#### Notes:

 * [Command line reference](https://diffoniq.com/help/arguments.htm)

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Diffoniq\Diffoniq.exe`
    * `%ProgramW6432%\Diffoniq\Diffoniq.exe`
    * `%ProgramFiles(x86)%\Diffoniq\Diffoniq.exe`
    * `%PATH%Diffoniq.exe`

### [ExamDiff](https://www.prestosoft.com/edp_examdiffpro.asp)

  * Cost: Paid
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_ExamDiff`
  * Supported binaries: .bin, .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise ExamDiff over other tools.

```
DiffTools.UseOrder(DiffTool.ExamDiff);
```

#### Notes:

 * [Command line reference](https://www.prestosoft.com/ps.asp?page=htmlhelp/edp/command_line_options)
 * `/nh`: do not add files or directories to comparison history
 * `/diffonly`: diff-only merge mode: hide the merge pane

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt" /nh /diffonly /dn1:"targetFile.txt" /dn2:"tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt" /nh /diffonly /dn1:"tempFile.txt" /dn2:"targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\ExamDiff Pro*\ExamDiff.exe`
    * `%ProgramW6432%\ExamDiff Pro*\ExamDiff.exe`
    * `%ProgramFiles(x86)%\ExamDiff Pro*\ExamDiff.exe`
    * `%PATH%ExamDiff.exe`

### [Guiffy](https://www.guiffy.com/)

  * Cost: Paid
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Guiffy`
  * Supported binaries: .bmp, .gif, .jpeg, .jpg, .png, .svg, .wbmp

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Guiffy over other tools.

```
DiffTools.UseOrder(DiffTool.Guiffy);
```

#### Notes:

 * [Command line reference](https://www.guiffy.com/help/GuiffyHelp/GuiffyCmd.html)
 * [Image Diff Tool](https://www.guiffy.com/Image-Diff-Tool.html)
 * `-ge1`: Forbid first file view Editing
 * `-ge2`: Forbid second file view Editing

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt" -ge2
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt" -ge1
   ```
  * Scanned paths:
    * `%ProgramFiles%\Guiffy\guiffy.exe`
    * `%ProgramW6432%\Guiffy\guiffy.exe`
    * `%ProgramFiles(x86)%\Guiffy\guiffy.exe`
    * `%PATH%guiffy.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt" -ge2
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt" -ge1
   ```
  * Scanned paths:
    * `/Applications/Guiffy/guiffyCL.command`
    * `%PATH%guiffyCL.command`

### [Kaleidoscope](https://kaleidoscope.app)

  * Cost: Paid
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Kaleidoscope`
  * Supported binaries: .bin, .bmp, .gif, .ico, .jpeg, .jpg, .png, .svg, .tif, .tiff

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Kaleidoscope over other tools.

```
DiffTools.UseOrder(DiffTool.Kaleidoscope);
```

#### OSX settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%ksdiff`

### [KDiff3](https://github.com/KDE/kdiff3)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_KDiff3`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise KDiff3 over other tools.

```
DiffTools.UseOrder(DiffTool.KDiff3);
```

#### Notes:

 * `--cs CreateBakFiles=0` to not save a `.orig` file when merging

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt" --cs CreateBakFiles=0
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt" --cs CreateBakFiles=0
   ```
  * Scanned paths:
    * `%ProgramFiles%\KDiff3\bin\kdiff3.exe`
    * `%ProgramW6432%\KDiff3\bin\kdiff3.exe`
    * `%ProgramFiles(x86)%\KDiff3\bin\kdiff3.exe`
    * `%ProgramFiles%\KDiff3\kdiff3.exe`
    * `%ProgramW6432%\KDiff3\kdiff3.exe`
    * `%ProgramFiles(x86)%\KDiff3\kdiff3.exe`
    * `%PATH%kdiff3.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt" --cs CreateBakFiles=0
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt" --cs CreateBakFiles=0
   ```
  * Scanned paths:
    * `/Applications/kdiff3.app/Contents/MacOS/kdiff3`
    * `%PATH%kdiff3`

### [MsExcelDiff](https://github.com/SimonCropp/MsOfficeDiff)

  * Cost: Requires Excel installed
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: False
  * Use shell execute: False
  * Create no window: True
  * Environment variable for custom install location: `DiffEngine_MsExcelDiff`
  * Supported binaries: .xls, .xlsx

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise MsExcelDiff over other tools.

```
DiffTools.UseOrder(DiffTool.MsExcelDiff);
```

#### Notes:

 * Install via `dotnet tool install -g MsExcelDiff`
 * Requires Spreadsheet Compare (Office Professional Plus / Microsoft 365 Apps for Enterprise)
 * Uses Microsoft's Spreadsheet Compare to show differences between workbooks

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%USERPROFILE%\.dotnet\tools\diffexcel.exe`
    * `%PATH%diffexcel.exe`

### [MsWordDiff](https://github.com/SimonCropp/MsOfficeDiff)

  * Cost: Requires Word installed
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: False
  * Use shell execute: False
  * Create no window: True
  * Environment variable for custom install location: `DiffEngine_MsWordDiff`
  * Supported binaries: .doc, .docx

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise MsWordDiff over other tools.

```
DiffTools.UseOrder(DiffTool.MsWordDiff);
```

#### Notes:

 * Install via `dotnet tool install -g MsWordDiff`
 * Uses Word's built-in document comparison feature

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%USERPROFILE%\.dotnet\tools\diffword.exe`
    * `%PATH%diffword.exe`

### [Neovim](https://neovim.io/)

  * Cost: Free with option to sponsor
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Neovim`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Neovim over other tools.

```
DiffTools.UseOrder(DiffTool.Neovim);
```

#### Notes:

 * https://neovim.io/doc/user/diff.html

#### Windows settings:

  * Example target on left arguments:
   ```
   -d "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -d "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Neovim\bin\nvim.exe`
    * `%ProgramW6432%\Neovim\bin\nvim.exe`
    * `%ProgramFiles(x86)%\Neovim\bin\nvim.exe`
    * `%PATH%nvim.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   -d "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -d "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%nvim`

#### Linux settings:

  * Example target on left arguments:
   ```
   -d "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -d "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%nvim`

### [P4Merge](https://www.perforce.com/products/helix-core-apps/merge-diff-tool-p4merge)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_P4Merge`
  * Supported binaries: .bmp, .gif, .jpeg, .jpg, .pbm, .pgm, .png, .ppm, .svg, .tif, .tiff, .xbm, .xpm

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise P4Merge over other tools.

```
DiffTools.UseOrder(DiffTool.P4Merge);
```

#### Windows settings:

  * Example target on left arguments for text:
   ```
   -C utf8-bom "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments for text:
   ```
   -C utf8-bom "tempFile.txt" "targetFile.txt"
   ```
  * Example target on left arguments for binary:
   ```
   "targetFile.png" "tempFile.png"
   ```
  * Example target on right arguments for binary:
   ```
   "tempFile.png" "targetFile.png"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Perforce\p4merge.exe`
    * `%ProgramW6432%\Perforce\p4merge.exe`
    * `%ProgramFiles(x86)%\Perforce\p4merge.exe`
    * `%PATH%p4merge.exe`

#### OSX settings:

  * Example target on left arguments for text:
   ```
   -C utf8-bom "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments for text:
   ```
   -C utf8-bom "tempFile.txt" "targetFile.txt"
   ```
  * Example target on left arguments for binary:
   ```
   "targetFile.png" "tempFile.png"
   ```
  * Example target on right arguments for binary:
   ```
   "tempFile.png" "targetFile.png"
   ```
  * Scanned paths:
    * `/Applications/p4merge.app/Contents/MacOS/p4merge`
    * `%PATH%p4merge`

#### Linux settings:

  * Example target on left arguments for text:
   ```
   -C utf8-bom "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments for text:
   ```
   -C utf8-bom "tempFile.txt" "targetFile.txt"
   ```
  * Example target on left arguments for binary:
   ```
   "targetFile.png" "tempFile.png"
   ```
  * Example target on right arguments for binary:
   ```
   "tempFile.png" "targetFile.png"
   ```
  * Scanned paths:
    * `%PATH%p4merge`

### [Rider](https://www.jetbrains.com/rider/)

  * Cost: Paid with free option for OSS
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Rider`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Rider over other tools.

```
DiffTools.UseOrder(DiffTool.Rider);
```

#### Notes:

 * https://www.jetbrains.com/help/rider/Command_Line_Differences_Viewer.html

#### Windows settings:

  * Example target on left arguments:
   ```
   diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%LOCALAPPDATA%\Programs\Rider*\bin\rider64.exe`
    * `%ProgramFiles%\JetBrains\JetBrains Rider *\bin\rider64.exe`
    * `%ProgramW6432%\JetBrains\JetBrains Rider *\bin\rider64.exe`
    * `%ProgramFiles(x86)%\JetBrains\JetBrains Rider *\bin\rider64.exe`
    * `%PATH%rider.cmd`

#### OSX settings:

  * Example target on left arguments:
   ```
   diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/Rider.app/Contents/MacOS/rider`
    * `/usr/local/bin/rider`
    * `%PATH%rider`

#### Linux settings:

  * Example target on left arguments:
   ```
   diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%HOME%/.local/share/JetBrains/Toolbox/apps/rider/bin/rider.sh`
    * `%PATH%rider.sh`

### [TkDiff](https://sourceforge.net/projects/tkdiff/)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_TkDiff`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise TkDiff over other tools.

```
DiffTools.UseOrder(DiffTool.TkDiff);
```

#### OSX settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/TkDiff.app/Contents/MacOS/tkdiff`
    * `%PATH%tkdiff`

### [TortoiseGitIDiff](https://tortoisegit.org/docs/tortoisegitmerge/)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: False
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_TortoiseGitIDiff`
  * Supported binaries: .bmp, .gif, .ico, .jpeg, .jpg, .png, .tif, .tiff

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise TortoiseGitIDiff over other tools.

```
DiffTools.UseOrder(DiffTool.TortoiseGitIDiff);
```

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\TortoiseGit\bin\TortoiseGitIDiff.exe`
    * `%ProgramW6432%\TortoiseGit\bin\TortoiseGitIDiff.exe`
    * `%ProgramFiles(x86)%\TortoiseGit\bin\TortoiseGitIDiff.exe`
    * `%PATH%TortoiseGitIDiff.exe`

### [TortoiseGitMerge](https://tortoisegit.org/docs/tortoisegitmerge/)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_TortoiseGitMerge`
  * Supported binaries: .bin, .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise TortoiseGitMerge over other tools.

```
DiffTools.UseOrder(DiffTool.TortoiseGitMerge);
```

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\TortoiseGit\bin\TortoiseGitMerge.exe`
    * `%ProgramW6432%\TortoiseGit\bin\TortoiseGitMerge.exe`
    * `%ProgramFiles(x86)%\TortoiseGit\bin\TortoiseGitMerge.exe`
    * `%PATH%TortoiseGitMerge.exe`

### [TortoiseIDiff](https://tortoisesvn.net/TortoiseIDiff.html)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: False
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_TortoiseIDiff`
  * Supported binaries: .bmp, .gif, .ico, .jpeg, .jpg, .png, .tif, .tiff

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise TortoiseIDiff over other tools.

```
DiffTools.UseOrder(DiffTool.TortoiseIDiff);
```

#### Windows settings:

  * Example target on left arguments:
   ```
   /left:"targetFile.txt" /right:"tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   /left:"tempFile.txt" /right:"targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\TortoiseSVN\bin\TortoiseIDiff.exe`
    * `%ProgramW6432%\TortoiseSVN\bin\TortoiseIDiff.exe`
    * `%ProgramFiles(x86)%\TortoiseSVN\bin\TortoiseIDiff.exe`
    * `%PATH%TortoiseIDiff.exe`

### [TortoiseMerge](https://tortoisesvn.net/TortoiseMerge.html)

  * Cost: Free
  * Is MDI: False
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_TortoiseMerge`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise TortoiseMerge over other tools.

```
DiffTools.UseOrder(DiffTool.TortoiseMerge);
```

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\TortoiseSVN\bin\TortoiseMerge.exe`
    * `%ProgramW6432%\TortoiseSVN\bin\TortoiseMerge.exe`
    * `%ProgramFiles(x86)%\TortoiseSVN\bin\TortoiseMerge.exe`
    * `%PATH%TortoiseMerge.exe`

### [Vim](https://www.vim.org/)

  * Cost: Free with option to donate
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Vim`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Vim over other tools.

```
DiffTools.UseOrder(DiffTool.Vim);
```

#### Notes:

 * [Options](http://vimdoc.sourceforge.net/htmldoc/options.html)
 * [Vim help files](https://vimhelp.org/)
 * [autoread](http://vimdoc.sourceforge.net/htmldoc/options.html#'autoread')
 * [nobackup](http://vimdoc.sourceforge.net/htmldoc/options.html#'backup')
 * [noswapfile](http://vimdoc.sourceforge.net/htmldoc/options.html#'swapfile')

#### Windows settings:

  * Example target on left arguments:
   ```
   -d "targetFile.txt" "tempFile.txt" -c "setl autoread | setl nobackup | set noswapfile"
   ```
  * Example target on right arguments:
   ```
   -d "tempFile.txt" "targetFile.txt" -c "setl autoread | setl nobackup | set noswapfile"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Vim\*\vim.exe`
    * `%ProgramW6432%\Vim\*\vim.exe`
    * `%ProgramFiles(x86)%\Vim\*\vim.exe`
    * `%PATH%vim.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   -d "targetFile.txt" "tempFile.txt" -c "setl autoread | setl nobackup | set noswapfile"
   ```
  * Example target on right arguments:
   ```
   -d "tempFile.txt" "targetFile.txt" -c "setl autoread | setl nobackup | set noswapfile"
   ```
  * Scanned paths:
    * `/Applications/MacVim.app/Contents/bin/mvim`
    * `%PATH%mvim`

### [WinMerge](https://winmerge.org/)

  * Cost: Free with option to donate
  * Is MDI: False
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_WinMerge`
  * Supported binaries: .bin, .bmp, .bw, .cut, .dds, .exr, .g3, .gif, .hdp, .hdr, .ico, .iff, .j2c, .j2k, .jif, .jng, .jp2, .jpe, .jpeg, .jpg, .jxr, .koa, .lbm, .mng, .pbm, .pcd, .pct, .pcx, .pfm, .pgm, .pic, .pict, .png, .ppm, .psd, .ras, .rgb, .rgba, .sgi, .svg, .targa, .tga, .tif, .tiff, .wap, .wbm, .wbmp, .wdp, .webp, .xbm, .xpm

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise WinMerge over other tools.

```
DiffTools.UseOrder(DiffTool.WinMerge);
```

#### Notes:

 * [Command line reference](https://manual.winmerge.org/en/Command_line.html).
 * `/u` Prevents WinMerge from adding paths to the Most Recently Used (MRU) list.
 * `/wl` Opens the left side as read-only.
 * `/dl` and `/dr` Specifies file descriptions in the title bar.
 * `/e` Enables close with a single Esc key press.
 * `/cfg Backup/EnableFile=0` disable backup files.

#### Windows settings:

  * Example target on left arguments:
   ```
   /u /wr /e "targetFile.txt" "tempFile.txt" /dl "targetFile.txt" /dr "tempFile.txt" /cfg Backup/EnableFile=0
   ```
  * Example target on right arguments:
   ```
   /u /wl /e "tempFile.txt" "targetFile.txt" /dl "tempFile.txt" /dr "targetFile.txt" /cfg Backup/EnableFile=0
   ```
  * Scanned paths:
    * `%ProgramFiles%\WinMerge\WinMergeU.exe`
    * `%ProgramW6432%\WinMerge\WinMergeU.exe`
    * `%ProgramFiles(x86)%\WinMerge\WinMergeU.exe`
    * `%LocalAppData%\Programs\WinMerge\WinMergeU.exe`
    * `%PATH%WinMergeU.exe`

## MDI tools


### [AraxisMerge](https://www.araxis.com/merge)

  * Cost: Paid
  * Is MDI: True
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_AraxisMerge`
  * Supported binaries: .bmp, .dib, .emf, .gif, .j2c, .j2k, .jif, .jp2, .jpc, .jpeg, .jpg, .jpx, .pbm, .pcx, .pgm, .png, .ppm, .ras, .svg, .tga, .tif, .tiff, .wmf

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise AraxisMerge over other tools.

```
DiffTools.UseOrder(DiffTool.AraxisMerge);
```

#### Notes:

 * [Supported image files](https://www.araxis.com/merge/documentation-windows/comparing-image-files.en)
 * [Windows command line usage](https://www.araxis.com/merge/documentation-windows/command-line.en)
 * [MacOS command line usage](https://www.araxis.com/merge/documentation-os-x/command-line.en)
 * [Installing MacOS command line](https://www.araxis.com/merge/documentation-os-x/installing.en)

#### Windows settings:

  * Example target on left arguments:
   ```
   /nowait "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   /nowait "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Araxis\Araxis Merge\Compare.exe`
    * `%ProgramW6432%\Araxis\Araxis Merge\Compare.exe`
    * `%ProgramFiles(x86)%\Araxis\Araxis Merge\Compare.exe`
    * `%PATH%Compare.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   -nowait "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   -nowait "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/Araxis Merge.app/Contents/Utilities/compare`
    * `%PATH%compare`

### [CodeCompare](https://www.devart.com/codecompare/)

  * Cost: Free and Paid
  * Is MDI: True
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_CodeCompare`

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise CodeCompare over other tools.

```
DiffTools.UseOrder(DiffTool.CodeCompare);
```

#### Notes:

 * [Command line reference](https://docs.devart.com/code-compare/using-command-line/comparing-via-command-line.html)
 * Launched with `/environment=standalone`, so a diff always opens in Code Compare rather than in a Visual Studio with the Code Compare extension, and never stops to ask which. [Environment on comparison opening](https://docs.devart.com/code-compare/using-command-line/choosing-environment-on-comparison-opening.html)

#### Windows settings:

  * Example target on left arguments:
   ```
   /environment=standalone "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   /environment=standalone "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Devart\Code Compare\CodeCompare.exe`
    * `%ProgramW6432%\Devart\Code Compare\CodeCompare.exe`
    * `%ProgramFiles(x86)%\Devart\Code Compare\CodeCompare.exe`
    * `%PATH%CodeCompare.exe`

### [Cursor](https://cursor.com)

  * Cost: Free and Paid
  * Is MDI: True
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: False
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Cursor`
  * Supported binaries: .bin, .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Cursor over other tools.

```
DiffTools.UseOrder(DiffTool.Cursor);
```

#### Notes:

 * [Command line reference](https://cursor.com/docs/configuration/shell)

#### Windows settings:

  * Example target on left arguments:
   ```
   --diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%LocalAppData%\Programs\cursor\Cursor.exe`
    * `%ProgramFiles%\Cursor\Cursor.exe`
    * `%ProgramW6432%\Cursor\Cursor.exe`
    * `%ProgramFiles(x86)%\Cursor\Cursor.exe`
    * `%PATH%Cursor.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   --diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/Cursor.app/Contents/MacOScursor`
    * `%PATH%cursor`

#### Linux settings:

  * Example target on left arguments:
   ```
   --diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%cursor`

### [Meld](https://meldmerge.org/)

  * Cost: Free
  * Is MDI: True
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_Meld`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise Meld over other tools.

```
DiffTools.UseOrder(DiffTool.Meld);
```

#### Notes:

 * While Meld is not MDI, it is treated as MDI since it uses a single shared process to managing multiple windows. As such it is not possible to close a Meld merge process for a specific diff. [Vote for this feature](https://gitlab.gnome.org/GNOME/meld/-/issues/584)

#### Windows settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%LOCALAPPDATA%\Programs\Meld\meld.exe`
    * `%ProgramFiles%\Meld\meld.exe`
    * `%ProgramW6432%\Meld\meld.exe`
    * `%ProgramFiles(x86)%\Meld\meld.exe`
    * `%PATH%meld.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/meld.app/Contents/MacOS/meld`
    * `%PATH%meld`

#### Linux settings:

  * Example target on left arguments:
   ```
   "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%meld`

### [SublimeMerge](https://www.sublimemerge.com/)

  * Cost: Paid
  * Is MDI: True
  * Supports auto-refresh: False
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_SublimeMerge`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise SublimeMerge over other tools.

```
DiffTools.UseOrder(DiffTool.SublimeMerge);
```

#### Notes:

 * While SublimeMerge is not MDI, it is treated as MDI since it uses a single shared process to managing multiple windows. As such it is not possible to close a Sublime merge process for a specific diff. [Vote for this feature](https://github.com/sublimehq/sublime_merge/issues/1168)

#### Windows settings:

  * Example target on left arguments:
   ```
   mergetool "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   mergetool "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Sublime Merge\smerge.exe`
    * `%ProgramW6432%\Sublime Merge\smerge.exe`
    * `%ProgramFiles(x86)%\Sublime Merge\smerge.exe`
    * `%PATH%smerge.exe`

#### OSX settings:

  * Example target on left arguments:
   ```
   mergetool "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   mergetool "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/Sublime Merge.app/Contents/SharedSupport/bin/smerge`
    * `/Applications/smerge.app/Contents/MacOS/smerge`
    * `%PATH%smerge`

#### Linux settings:

  * Example target on left arguments:
   ```
   mergetool "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   mergetool "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%smerge`

### [VisualDiffer](https://visualdiffer.com)

  * Cost: Free
  * Is MDI: True
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_VisualDiffer`
  * Supported binaries: .doc, .docx, .pdf

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise VisualDiffer over other tools.

```
DiffTools.UseOrder(DiffTool.VisualDiffer);
```

#### Notes:

 * `visdiff` runs inside the macOS sandbox, see [Sandbox and Trusted Paths](https://wiki.visualdiffer.com/unixshell.html#sandbox_and_trusted_paths) for more information

#### OSX settings:

  * Example target on left arguments:
   ```
   --no-warning "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --no-warning "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/VisualDiffer.app/Contents/Helpers/visdiff`
    * `%PATH%visdiff`

### [VisualStudio](https://docs.microsoft.com/en-us/visualstudio/ide/reference/diff)

  * Cost: Paid and free options
  * Is MDI: True
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: True
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_VisualStudio`
  * Supported binaries: .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise VisualStudio over other tools.

```
DiffTools.UseOrder(DiffTool.VisualStudio);
```

#### Windows settings:

  * Example target on left arguments:
   ```
   /diff "targetFile.txt" "tempFile.txt" "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   /diff "tempFile.txt" "targetFile.txt" "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%ProgramFiles%\Microsoft Visual Studio\*\Preview\Common7\IDE\devenv.exe`
    * `%ProgramW6432%\Microsoft Visual Studio\*\Preview\Common7\IDE\devenv.exe`
    * `%ProgramFiles(x86)%\Microsoft Visual Studio\*\Preview\Common7\IDE\devenv.exe`
    * `%ProgramFiles%\Microsoft Visual Studio\*\Community\Common7\IDE\devenv.exe`
    * `%ProgramW6432%\Microsoft Visual Studio\*\Community\Common7\IDE\devenv.exe`
    * `%ProgramFiles(x86)%\Microsoft Visual Studio\*\Community\Common7\IDE\devenv.exe`
    * `%ProgramFiles%\Microsoft Visual Studio\*\Professional\Common7\IDE\devenv.exe`
    * `%ProgramW6432%\Microsoft Visual Studio\*\Professional\Common7\IDE\devenv.exe`
    * `%ProgramFiles(x86)%\Microsoft Visual Studio\*\Professional\Common7\IDE\devenv.exe`
    * `%ProgramFiles%\Microsoft Visual Studio\*\Enterprise\Common7\IDE\devenv.exe`
    * `%ProgramW6432%\Microsoft Visual Studio\*\Enterprise\Common7\IDE\devenv.exe`
    * `%ProgramFiles(x86)%\Microsoft Visual Studio\*\Enterprise\Common7\IDE\devenv.exe`
    * `%PATH%devenv.exe`

### [VisualStudioCode](https://code.visualstudio.com)

  * Cost: Free
  * Is MDI: True
  * Supports auto-refresh: True
  * Supports text files: True
  * Use shell execute: False
  * Create no window: False
  * Environment variable for custom install location: `DiffEngine_VisualStudioCode`
  * Supported binaries: .bin, .svg

#### Tool order:

Use [tool order](diff-tool.order.md) to prioritise VisualStudioCode over other tools.

```
DiffTools.UseOrder(DiffTool.VisualStudioCode);
```

#### Notes:

 * [Command line reference](https://code.visualstudio.com/docs/editor/command-line)
 * When a change is accepted by editing in the diff view, VS Code saves the file using `files.eol` (`crlf` on Windows by default), which can change its line endings. Consumers that require a specific line ending (for example [Verify](https://github.com/VerifyTests/Verify), which rejects a verified file containing `crlf`) can break. Install the [EditorConfig extension](https://marketplace.visualstudio.com/items?itemName=EditorConfig.EditorConfig) to honor `end_of_line` from `.editorconfig` on save, or set `"files.eol": "\n"`.

#### Windows settings:

  * Example target on left arguments:
   ```
   --diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%LocalAppData%\Programs\Microsoft VS Code\bin\code.cmd`
    * `%ProgramFiles%\Microsoft VS Code\bin\code.cmd`
    * `%ProgramW6432%\Microsoft VS Code\bin\code.cmd`
    * `%ProgramFiles(x86)%\Microsoft VS Code\bin\code.cmd`
    * `%PATH%code.cmd`

#### OSX settings:

  * Example target on left arguments:
   ```
   --diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code`
    * `%PATH%code`

#### Linux settings:

  * Example target on left arguments:
   ```
   --diff "targetFile.txt" "tempFile.txt"
   ```
  * Example target on right arguments:
   ```
   --diff "tempFile.txt" "targetFile.txt"
   ```
  * Scanned paths:
    * `%PATH%code`
