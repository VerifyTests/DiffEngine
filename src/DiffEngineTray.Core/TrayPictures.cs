/// <summary>
/// The tray's pictures for every head: the icons, which the Windows head embeds and the core embeds as
/// well as the PNGs macOS takes and the bitmaps a Linux tray's pixels are read from, and the menu's
/// glyphs as PNGs, which WinForms, dbusmenu and AppKit all take as they are.
/// </summary>
static class TrayPictures
{
    static readonly byte[] defaultIco = Bytes("default.ico");
    static readonly byte[] activeIco = Bytes("active.ico");
    static readonly byte[] defaultPng = Bytes("default.png");
    static readonly byte[] activePng = Bytes("active.png");

    // Lucide has no Visual Studio logo, so the solution item keeps its own picture, at the one size it has.
    static readonly byte[] solutionPng = Bytes("vs.png");

    /// <summary>
    /// The menu's glyphs by item name, rendered from Lucide at build time (IconifyBundleRasterSizes in
    /// the project), so each comes at every size a menu asks for rather than scaled from one.
    /// </summary>
    static readonly Dictionary<string, IconifyBundle.Icon> glyphs = new()
    {
        ["exit"] = IconifyBundle.Lucide.LogOut,
        ["options"] = IconifyBundle.Lucide.Settings,
        ["folder"] = IconifyBundle.Lucide.FolderOpen,
        ["link"] = IconifyBundle.Lucide.Link,
        ["delete"] = IconifyBundle.Lucide.CircleX,
        ["accept"] = IconifyBundle.Lucide.CircleCheck,
        ["acceptAll"] = IconifyBundle.Lucide.CheckCheck,
        ["discard"] = IconifyBundle.Lucide.CircleMinus
    };

    /// <summary>
    /// At 48 pixels, the one size the icons have, which a panel scales to its own.
    /// </summary>
    public static byte[]? Pixels(TrayIcon icon, int size) =>
        IconPixels.FromIco(icon == TrayIcon.Active ? activeIco : defaultIco, size);

    /// <summary>
    /// 48 pixels, which StatusItem draws at the menu bar's height, sharp on any display.
    /// </summary>
    public static byte[] Png(TrayIcon icon) =>
        icon == TrayIcon.Active ? activePng : defaultPng;

    /// <summary>
    /// The glyph at <paramref name="size" /> pixels, or the smallest rendered size above it (the largest
    /// for a size beyond them all), so a menu scales a glyph down if at all. The solution's logo is 24
    /// pixels whatever is asked for.
    /// </summary>
    public static byte[]? Glyph(string name, int size)
    {
        if (name == "solution")
        {
            return solutionPng;
        }

        if (!glyphs.TryGetValue(name, out var icon))
        {
            return null;
        }

        var sizes = icon.PngSizes;
        var pick = sizes.Where(_ => _ >= size).DefaultIfEmpty(sizes.Max()).Min();
        return icon.Png(pick).ToArray();
    }

    static byte[] Bytes(string name)
    {
        using var stream = typeof(TrayPictures).Assembly.GetManifestResourceStream($"DiffEngineTray.Images.{name}")!;
        using var memory = new MemoryStream();
        stream.CopyTo(memory);
        return memory.ToArray();
    }
}
