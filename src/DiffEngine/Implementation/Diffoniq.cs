namespace DiffEngine;

static partial class Implementation
{
    public static Definition Diffoniq() =>
        new(
            Tool: DiffTool.Diffoniq,
            Url: "https://diffoniq.com",
            AutoRefresh: false,
            IsMdi: false,
            SupportsText: true,
            UseShellExecute: true,
            RequiresTarget: true,
            Cost: "Paid",
            BinaryExtensions:
            [
                ".7z",
                ".bmp",
                ".docx",
                ".epub",
                ".gif",
                ".jpeg",
                ".jpg",
                ".odt",
                ".png",
                ".pptx",
                ".tif",
                ".tiff",
                ".webp",
                ".xlsx",
                ".zip"
            ],
            OsSupport: new(
                Windows: new(
                    "Diffoniq.exe",
                    new(
                        Left: (temp, target) => $"\"{target}\" \"{temp}\"",
                        Right: (temp, target) => $"\"{temp}\" \"{target}\""),
                    @"%ProgramFiles%\Diffoniq\")),
            Notes: " * [Command line reference](https://diffoniq.com/help/arguments.htm)");
}
