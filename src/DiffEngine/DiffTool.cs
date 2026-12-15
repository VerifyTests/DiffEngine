namespace DiffEngine;

// The order of this enum determines the default tool priority in DiffTools.Resolved.
// Keep this order in sync with Definitions.Tools.
public enum DiffTool
{
    MsWordDiff,
    MsExcelDiff,
    BeyondCompare,
    P4Merge,
    Kaleidoscope,
    DeltaWalker,
    WinMerge,
    TortoiseMerge,
    TortoiseGitMerge,
    TortoiseGitIDiff,
    TortoiseIDiff,
    KDiff3,
    TkDiff,
    Guiffy,
    ExamDiff,
    Diffinity,
    Rider,
    Vim,
    Neovim,
    AraxisMerge,
    Meld,
    SublimeMerge,
    VisualDiffer,
    Diffoniq,
    CodeCompare,
    VisualStudioCode,
    VisualStudio,
    Cursor,

    // Last, so it is the fallback used only when nothing else is installed. Bundled inside the
    // DiffEngine package, so unlike every other entry it is always present.
    DiffEngineViewer,
}