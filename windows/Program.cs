using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Media;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        try
        {
            string state = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "FlappyDrone");
            using (var window = new GameWindow(AppDomain.CurrentDomain.BaseDirectory, state)) Application.Run(window);
        }
        catch (Exception error)
        {
            MessageBox.Show(error.Message, "Flappy Drone", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }
}

internal static class ControlPreferences
{
    public static ControlProfile Load(string directory)
    {
        try
        {
            string[] lines = File.ReadAllLines(Path.Combine(directory, "controls.txt"));
            InputMode mode;
            if (lines.Length == 0 || !Enum.TryParse(lines[0], out mode) || !Enum.IsDefined(typeof(InputMode), mode))
                return new ControlProfile();
            if (mode != InputMode.Radio) return new ControlProfile { Mode = mode };
            double low, high;
            if (lines.Length == 5 && lines[1].Length > 0 && lines[2].Length > 0
                && double.TryParse(lines[3], NumberStyles.Float, CultureInfo.InvariantCulture, out low)
                && double.TryParse(lines[4], NumberStyles.Float, CultureInfo.InvariantCulture, out high)
                && low >= 0 && low <= 1 && high >= 0 && high <= 1 && Math.Abs(high - low) >= 0.18)
                return new ControlProfile { Mode = mode, Device = lines[1], Axis = lines[2], Low = low, High = high };
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
        return new ControlProfile();
    }

    public static void Save(string directory, ControlProfile profile)
    {
        Directory.CreateDirectory(directory);
        string file = Path.Combine(directory, "controls.txt");
        string stage = Path.Combine(directory, "controls-" + Guid.NewGuid().ToString("N") + ".tmp");
        try
        {
            var lines = new List<string> { profile.Mode.ToString() };
            if (profile.Mode == InputMode.Radio)
            {
                lines.AddRange(new[] { profile.Device, profile.Axis, profile.Low.ToString("R", CultureInfo.InvariantCulture),
                    profile.High.ToString("R", CultureInfo.InvariantCulture) });
            }
            File.WriteAllLines(stage, lines, Encoding.UTF8);
            if (File.Exists(file)) File.Replace(stage, file, null);
            else File.Move(stage, file);
        }
        finally { if (File.Exists(stage)) File.Delete(stage); }
    }
}

internal sealed class GameWindow : Form
{
    private enum Screen { Title, Playing, Paused, Result, ScoreLocked, ConfirmScoreReset }
    private const int WorldWidth = 480, WorldHeight = 320;
    private const double Step = 1.0 / 60;
    private static readonly Color Ink = ControlsSetup.Ink;
    private static readonly Color Teal = ControlsSetup.Teal;
    private static readonly Color Ivory = ControlsSetup.TextColor;
    private static readonly Color Copper = ControlsSetup.Copper;
    private static readonly Color Muted = ControlsSetup.Muted;
    private static readonly byte[] PngHeader = { 137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82 };
    private static readonly Rectangle Primary = new Rectangle(24, 167, 140, 32);
    private static readonly Rectangle Settings = new Rectangle(24, 208, 140, 31);
    private static readonly Rectangle CardPrimary = new Rectangle(117, 185, 114, 32);
    private static readonly Rectangle CardSecondary = new Rectangle(248, 185, 114, 32);

    private readonly Timer timer = new Timer { Interval = 8 };
    private readonly ControllerInput input = new ControllerInput();
    private readonly HashSet<Keys> keys = new HashSet<Keys>();
    private readonly Stopwatch clock = Stopwatch.StartNew();
    private readonly Random seeds = new Random();
    private readonly Dictionary<string, SoundPlayer> audio = new Dictionary<string, SoundPlayer>();
    private readonly Font titleFont = MakeFont(36, true);
    private readonly Font headingFont = MakeFont(24, true);
    private readonly Font bigFont = MakeFont(31, true);
    private readonly Font regularFont = MakeFont(12);
    private readonly Font buttonFont = MakeFont(13, true);
    private readonly Font smallFont = MakeFont(10);
    private readonly Font labelFont = MakeFont(10, true);
    private readonly string stateDirectory;
    private readonly FlightSession game;
    private readonly DesktopBest best;
    private readonly Image title;
    private ControlProfile profile;
    private InputMode runMode;
    private XboxSample xbox;
    private Screen screen;
    private bool foreground, configuring, disconnected, inputAvailable;
    private string notice;
    private double target = 0.5;
    private double previous, credit;
    private PointF mouse = new PointF(-1, -1);

    public GameWindow(string root, string stateDirectory)
    {
        this.stateDirectory = stateDirectory;
        Text = "Flappy Drone";
        ClientSize = new Size(960, 640);
        MinimumSize = new Size(680, 475);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Ink;
        DoubleBuffered = true;
        KeyPreview = true;
        ResizeRedraw = true;
        SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint, true);
        string cabinet = Path.Combine(root, "cabinet");
        title = LoadTitleImage(Path.Combine(root, "menu.png"));
        best = new DesktopBest(stateDirectory);
        profile = ControlPreferences.Load(stateDirectory);
        screen = best.Locked ? Screen.ScoreLocked : Screen.Title;
        game = new FlightSession(cabinet);
        foreach (string cue in new[] { "launch", "point", "crash" })
        {
            string file = Path.Combine(cabinet, "media", cue + ".wav");
            if (File.Exists(file)) audio[cue] = new SoundPlayer(file);
        }
        game.Cue += PlayCue;
        timer.Tick += Tick;
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        input.Attach(Handle);
    }

    protected override void WndProc(ref Message message)
    {
        if (input != null) input.ProcessMessage(message.Msg, message.WParam, message.LParam);
        base.WndProc(ref message);
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        foreground = true;
        previous = clock.Elapsed.TotalSeconds;
        timer.Start();
    }

    protected override void OnActivated(EventArgs e)
    {
        base.OnActivated(e);
        foreground = true;
    }

    protected override void OnDeactivate(EventArgs e)
    {
        base.OnDeactivate(e);
        keys.Clear();
        foreground = false;
        if (screen == Screen.Playing) Change(Screen.Paused);
    }

    private static Font MakeFont(float size, bool bold = false)
    {
        return new Font("Segoe UI", size, bold ? FontStyle.Bold : FontStyle.Regular, GraphicsUnit.Pixel);
    }

    private void PlayCue(string cue)
    {
        SoundPlayer player;
        if (audio.TryGetValue(cue, out player))
        {
            try { player.Play(); }
            catch (InvalidOperationException) { }
        }
    }

    private InputMode ActiveMode()
    {
        return profile.Mode == InputMode.Auto ? (xbox.Connected ? InputMode.Xbox : InputMode.Keyboard) : profile.Mode;
    }

    private JoystickAxis RadioAxis()
    {
        var radio = input.Joysticks.FirstOrDefault(device => device.Id == profile.Device);
        return radio == null ? null : radio.Axes.FirstOrDefault(axis => axis.Id == profile.Axis && axis.HasValue);
    }

    private bool Ready(InputMode mode)
    {
        return mode == InputMode.Keyboard || (mode == InputMode.Xbox && xbox.Connected)
            || (mode == InputMode.Radio && RadioAxis() != null);
    }

    private void Change(Screen next)
    {
        screen = next;
        credit = 0;
        Invalidate();
    }

    private void Tick(object sender, EventArgs e)
    {
        double now = clock.Elapsed.TotalSeconds;
        double elapsed = Math.Min(0.10, now - previous);
        previous = now;
        xbox = input.Poll();
        if (!foreground || configuring) return;
        bool canControl = Ready(screen == Screen.Paused || screen == Screen.Playing ? runMode : ActiveMode());
        if (canControl != inputAvailable) Invalidate();
        inputAvailable = canControl;

        if (xbox.Back) Back();
        else if (xbox.Accept) Accept();
        if (screen == Screen.Playing)
        {
            if (!Ready(runMode))
            {
                disconnected = true;
                Change(Screen.Paused);
                return;
            }
            credit += elapsed;
            while (credit >= Step && screen == Screen.Playing)
            {
                credit -= Step;
                StepFlight();
            }
            Invalidate();
        }
    }

    private void StepFlight()
    {
        if (runMode == InputMode.Xbox)
            target = ControlProfile.MoveTarget(target, xbox.LeftTrigger, xbox.RightTrigger, Step);
        else if (runMode == InputMode.Radio)
        {
            var axis = RadioAxis();
            if (axis != null) target = profile.Height(axis.Value);
        }
        else target = ControlProfile.MoveTarget(target, keys.Contains(Keys.Down) ? 1 : 0, keys.Contains(Keys.Up) ? 1 : 0, Step);

        game.Step(target);
        if (game.Finished)
        {
            SaveRunBest();
            Change(best.Locked ? Screen.ScoreLocked : Screen.Result);
        }
    }

    private void SaveRunBest()
    {
        if (game.Score > best.Best && !best.Save(game.Score)) notice = "Couldn’t save the new best.";
    }

    private void Accept()
    {
        if (screen == Screen.Title || screen == Screen.Result)
        {
            runMode = ActiveMode();
            if (!Ready(runMode)) { OpenControls(); return; }
            notice = null;
            disconnected = false;
            var axis = runMode == InputMode.Radio ? RadioAxis() : null;
            target = axis == null ? 0.5 : profile.Height(axis.Value);
            game.Reset(seeds.Next(1, int.MaxValue));
            Change(Screen.Playing);
        }
        else if (screen == Screen.Paused)
        {
            if (!Ready(runMode)) { OpenControls(); return; }
            disconnected = false;
            Change(Screen.Playing);
        }
        else if (screen == Screen.ScoreLocked) Change(Screen.ConfirmScoreReset);
        else if (screen == Screen.ConfirmScoreReset)
        {
            if (best.Reset()) { notice = null; Change(Screen.Title); }
            else { notice = "Couldn’t archive the old score. Check local storage."; Change(Screen.ScoreLocked); }
        }
    }

    private void Back()
    {
        if (screen == Screen.Playing) Change(Screen.Paused);
        else if (screen == Screen.Paused)
        {
            SaveRunBest();
            Change(best.Locked ? Screen.ScoreLocked : Screen.Title);
        }
        else if (screen == Screen.Result) Change(Screen.Title);
        else if (screen == Screen.ConfirmScoreReset) Change(Screen.ScoreLocked);
        else if (screen == Screen.ScoreLocked) Close();
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        base.OnFormClosing(e);
        if (!e.Cancel && (screen == Screen.Playing || screen == Screen.Paused)) SaveRunBest();
    }

    private void OpenControls()
    {
        if (configuring) return;
        if (screen == Screen.Playing) Change(Screen.Paused);
        configuring = true;
        timer.Stop();
        keys.Clear();
        try
        {
            using (var setup = new ControlsSetup(input, profile))
            {
                if (setup.ShowDialog(this) == DialogResult.OK)
                {
                    profile = setup.Profile;
                    try { ControlPreferences.Save(stateDirectory, profile); }
                    catch (IOException) { notice = "Controls are active for this session only."; }
                    catch (UnauthorizedAccessException) { notice = "Controls are active for this session only."; }
                    xbox = input.Poll();
                    if (screen == Screen.Paused) runMode = ActiveMode();
                }
            }
        }
        finally
        {
            input.Attach(Handle);
            input.Poll();
            previous = clock.Elapsed.TotalSeconds;
            configuring = false;
            timer.Start();
            Invalidate();
        }
    }

    protected override bool IsInputKey(Keys keyData)
    {
        Keys key = keyData & Keys.KeyCode;
        return key == Keys.Up || key == Keys.Down || key == Keys.Enter || key == Keys.Space
            || key == Keys.Escape || key == Keys.C || key == Keys.F1 || base.IsInputKey(keyData);
    }

    protected override void OnKeyDown(KeyEventArgs e)
    {
        base.OnKeyDown(e);
        if (!keys.Add(e.KeyCode)) return;
        switch (e.KeyCode)
        {
            case Keys.Enter: case Keys.Space: Accept(); break;
            case Keys.Escape: Back(); break;
            case Keys.C: case Keys.F1: OpenControls(); break;
            case Keys.Up: case Keys.Down: break;
            default: return;
        }
        e.Handled = true;
    }

    protected override void OnKeyUp(KeyEventArgs e)
    {
        keys.Remove(e.KeyCode);
        base.OnKeyUp(e);
    }

    private RectangleF Viewport()
    {
        float scale = Math.Min(ClientSize.Width / (float)WorldWidth, ClientSize.Height / (float)WorldHeight);
        return new RectangleF((ClientSize.Width - WorldWidth * scale) / 2, (ClientSize.Height - WorldHeight * scale) / 2,
            WorldWidth * scale, WorldHeight * scale);
    }

    private PointF World(Point point)
    {
        var view = Viewport();
        float scale = view.Width / WorldWidth;
        return new PointF((point.X - view.Left) / scale, (point.Y - view.Top) / scale);
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        mouse = World(e.Location);
        Invalidate();
        base.OnMouseMove(e);
    }

    protected override void OnMouseLeave(EventArgs e)
    {
        mouse = new PointF(-1, -1);
        Invalidate();
        base.OnMouseLeave(e);
    }

    protected override void OnMouseUp(MouseEventArgs e)
    {
        base.OnMouseUp(e);
        if (e.Button != MouseButtons.Left) return;
        var point = World(e.Location);
        if (screen == Screen.Title)
        {
            if (((RectangleF)Primary).Contains(point)) Accept();
            else if (((RectangleF)Settings).Contains(point)) OpenControls();
        }
        else if (screen != Screen.Playing)
        {
            if (((RectangleF)CardPrimary).Contains(point)) Accept();
            else if (((RectangleF)CardSecondary).Contains(point))
            {
                if (screen == Screen.Paused) OpenControls(); else Back();
            }
        }
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        var g = e.Graphics;
        var view = Viewport();
        if (view.Width <= 0) return;
        g.TranslateTransform(view.Left, view.Top);
        g.ScaleTransform(view.Width / WorldWidth, view.Height / WorldHeight);
        g.SetClip(new Rectangle(0, 0, WorldWidth, WorldHeight));
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        if (screen == Screen.Title) DrawTitle(g);
        else if (screen == Screen.ScoreLocked || screen == Screen.ConfirmScoreReset) DrawScoreLock(g);
        else
        {
            game.Draw(g);
            if (screen != Screen.Playing) DrawFlightCard(g);
        }
    }

    private void DrawArt(Graphics g)
    {
        var frame = new Rectangle(0, 0, WorldWidth, WorldHeight);
        if (title == null)
        {
            using (var backdrop = new LinearGradientBrush(frame, Ink, ControlsSetup.Panel, 25f))
                g.FillRectangle(backdrop, frame);
            return;
        }
        float scale = Math.Max(WorldWidth / (float)title.Width, WorldHeight / (float)title.Height);
        float width = WorldWidth / scale, height = WorldHeight / scale;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.DrawImage(title, frame, (title.Width - width) / 2, (title.Height - height) / 2, width, height, GraphicsUnit.Pixel);
    }

    private static Image LoadTitleImage(string path)
    {
        try
        {
            using (var stream = File.OpenRead(path))
            {
                const int MaxEncodedBytes = 8 * 1024 * 1024, MaxDimension = 2048;
                var header = new byte[24];
                if (stream.Length > MaxEncodedBytes || stream.Read(header, 0, header.Length) != header.Length
                    || !PngHeader.SequenceEqual(header.Take(PngHeader.Length))) return null;
                int width = PngDimension(header, 16), height = PngDimension(header, 20);
                if (width <= 0 || width > MaxDimension || height <= 0 || height > MaxDimension) return null;

                stream.Position = 0;
                using (var source = Image.FromStream(stream, false, true))
                    return source.Width == width && source.Height == height ? new Bitmap(source) : null;
            }
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
        catch (ArgumentException) { }
        catch (ExternalException) { }
        // GDI+ can report this both for invalid images and when memory is scarce.
        catch (OutOfMemoryException) { }
        return null;
    }

    private static int PngDimension(byte[] header, int offset)
    {
        return (header[offset] << 24) | (header[offset + 1] << 16) | (header[offset + 2] << 8) | header[offset + 3];
    }

    private void DrawTitle(Graphics g)
    {
        DrawArt(g);
        using (var shade = new LinearGradientBrush(new Rectangle(0, 0, 342, 320), Color.FromArgb(248, Ink), Color.FromArgb(0, Ink), 0f))
            g.FillRectangle(shade, 0, 0, 342, 320);
        Fill(g, Color.FromArgb(216, Ink), new Rectangle(0, 275, 480, 45));
        Fill(g, Copper, new Rectangle(24, 22, 33, 2));
        Write(g, "FLAPPY", titleFont, Ivory, 22, 39);
        Write(g, "DRONE", titleFont, Teal, 22, 75);
        Write(g, "ENDLESS BEST  " + best.Best, labelFont, Copper, 24, 130);
        Button(g, Primary, "Fly", true);
        Button(g, Settings, "Controls", false);
        var mode = ActiveMode();
        var help = mode == InputMode.Xbox ? (xbox.Connected ? "XBOX  ·  RT RAISE  /  LT LOWER  ·  A FLY" : "XBOX CONTROLLER DISCONNECTED")
            : mode == InputMode.Radio ? (RadioAxis() != null ? "USB RADIO  ·  THROTTLE SETS HEIGHT  ·  ENTER FLY" : "USB RADIO DISCONNECTED  ·  OPEN CONTROLS")
            : "KEYBOARD  ·  ↑↓ HEIGHT  ·  ENTER FLY";
        Write(g, help, labelFont, Ivory, 24, 283);
        Write(g, "C  Controls", smallFont, Muted, 24, 301);
        WriteRight(g, "DefyGravityFPV / Variable Gravity", smallFont, Muted, 456, 301);
        if (!string.IsNullOrEmpty(notice)) Write(g, notice, smallFont, Copper, 24, 251);
    }

    private void DrawScoreLock(Graphics g)
    {
        DrawArt(g);
        Card(g);
        bool confirm = screen == Screen.ConfirmScoreReset;
        Center(g, confirm ? "Reset Endless best?" : "Scores locked", headingFont, Ivory, 240, 92);
        Center(g, confirm ? "Endless best resets to zero." : "The saved score could not be verified.", regularFont, Muted, 240, 133);
        if (confirm) Center(g, "The old files will be archived.", smallFont, Muted, 240, 151);
        else if (notice != null) Center(g, notice, smallFont, Copper, 240, 151);
        Button(g, CardPrimary, "Reset", true);
        Button(g, CardSecondary, confirm ? "Cancel" : "Exit", false);
    }

    private void DrawFlightCard(Graphics g)
    {
        Card(g);
        bool paused = screen == Screen.Paused;
        Center(g, paused ? "Paused" : "Run over", headingFont, Ivory, 240, 90);
        if (paused)
        {
            string detail = disconnected && !Ready(runMode) ? "Controller disconnected" : "B / Esc  Back to title";
            Center(g, detail, regularFont, Muted, 240, 142);
        }
        else
        {
            Center(g, game.Score.ToString(), bigFont, Teal, 182, 115);
            Center(g, best.Best.ToString(), bigFont, Copper, 298, 115);
            Center(g, "PIPES", labelFont, Ivory, 182, 155);
            Center(g, "BEST", labelFont, Ivory, 298, 155);
        }
        Button(g, CardPrimary, paused ? "Resume" : "Retry", true);
        Button(g, CardSecondary, paused ? "Controls" : "Title", false);
        if (notice != null) Center(g, notice, smallFont, Copper, 240, 226);
    }

    private static void Card(Graphics g)
    {
        Fill(g, Color.FromArgb(159, Ink), new Rectangle(0, 0, 480, 320));
        var panel = new Rectangle(88, 73, 304, 176);
        Fill(g, Color.FromArgb(248, ControlsSetup.Panel), panel);
        Fill(g, Copper, new Rectangle(panel.Left, panel.Top, panel.Width, 2));
    }

    private void Button(Graphics g, Rectangle rect, string text, bool primary)
    {
        bool hovered = ((RectangleF)rect).Contains(mouse);
        var fill = primary ? (hovered ? Color.FromArgb(172, 246, 222) : Teal)
            : (hovered ? Color.FromArgb(76, 91, 110) : Color.FromArgb(224, ControlsSetup.Panel));
        Fill(g, fill, rect);
        if (!primary)
            using (var outline = new Pen(Color.FromArgb(100, Muted))) g.DrawRectangle(outline, rect);
        Center(g, text, buttonFont, primary ? Ink : Ivory, rect.X + rect.Width / 2, rect.Y + 7);
    }

    private static void Fill(Graphics g, Color color, Rectangle area)
    {
        using (var brush = new SolidBrush(color)) g.FillRectangle(brush, area);
    }

    private static void Write(Graphics g, string text, Font font, Color color, float x, float y)
    {
        using (var brush = new SolidBrush(color)) g.DrawString(text, font, brush, x, y);
    }

    private static void Center(Graphics g, string text, Font font, Color color, float x, float y)
    {
        Write(g, text, font, color, x - g.MeasureString(text, font).Width / 2, y);
    }

    private static void WriteRight(Graphics g, string text, Font font, Color color, float x, float y)
    {
        Write(g, text, font, color, x - g.MeasureString(text, font).Width, y);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            timer.Dispose();
            input.Dispose();
            if (game != null) game.Dispose();
            if (title != null) title.Dispose();
            foreach (var player in audio.Values) player.Dispose();
            foreach (var font in new[] { titleFont, headingFont, bigFont, regularFont, buttonFont, smallFont, labelFont }) font.Dispose();
        }
        base.Dispose(disposing);
    }
}
