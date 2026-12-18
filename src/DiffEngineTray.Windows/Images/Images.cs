/// <summary>
/// Decoded on first use rather than all together.
/// <para>
/// A static constructor decoded all eleven the moment anything touched one, and the first thing to
/// touch one is the tray icon - before the icon exists, so the cost is time the user spends looking
/// at an empty notification area. Only <see cref="Default" /> is wanted then. Of the nine menu
/// images, four are on the fixed menu items and five are only ever shown when something is pending,
/// so most of that decoding was for a menu that may never have anything in it.
/// </para>
/// <para>
/// The <see cref="Lazy{T}" /> fields still initialise together, which is fine: constructing one
/// allocates and nothing more. Thread safe by default, and it has to be, because the icon is set
/// from the scan timer as well as from the UI thread.
/// </para>
/// </summary>
public static class Images
{
    public static Icon Active => active.Value;
    public static Icon Default => defaultIcon.Value;
    public static Image Exit => exit.Value;
    public static Image Delete => delete.Value;
    public static Image AcceptAll => acceptAll.Value;
    public static Image Accept => accept.Value;
    public static Image Discard => discard.Value;
    public static Image VisualStudio => visualStudio.Value;
    public static Image Folder => folder.Value;
    public static Image Options => options.Value;
    public static Image Link => link.Value;

    static Lazy<Icon> active = LazyIcon("active.ico");
    static Lazy<Icon> defaultIcon = LazyIcon("default.ico");
    static Lazy<Image> exit = LazyGlyph("exit");
    static Lazy<Image> delete = LazyGlyph("delete");
    static Lazy<Image> acceptAll = LazyGlyph("acceptAll");
    static Lazy<Image> accept = LazyGlyph("accept");
    static Lazy<Image> discard = LazyGlyph("discard");
    static Lazy<Image> visualStudio = LazyGlyph("solution");
    static Lazy<Image> folder = LazyGlyph("folder");
    static Lazy<Image> options = LazyGlyph("options");
    static Lazy<Image> link = LazyGlyph("link");

    /// <summary>
    /// The size a menu draws its images at: 16 logical pixels, scaled by the system DPI the process is
    /// aware of (SystemAware, set in Program). Picked at that size, a glyph is drawn as rendered rather
    /// than scaled from another.
    /// </summary>
    static Lazy<int> glyphSize = new(() =>
    {
        using var graphics = Graphics.FromHwnd(IntPtr.Zero);
        return (int) Math.Round(16 * graphics.DpiX / 96);
    });

    static Lazy<Icon> LazyIcon(string name) =>
        new(() =>
        {
            using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream($"DiffEngineTray.Images.{name}")!;
            return new Icon(stream);
        });

    static Lazy<Image> LazyGlyph(string name) =>
        new(() =>
        {
            // Copied out of the decoded image, which GDI+ needs its stream open for as long as it lives.
            using var stream = new MemoryStream(TrayPictures.Glyph(name, glyphSize.Value)!);
            using var decoded = Image.FromStream(stream);
            return new Bitmap(decoded);
        });
}
