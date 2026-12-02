using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

internal static class WindowsLaunchTest
{
    private const BindingFlags Fields = BindingFlags.Instance | BindingFlags.NonPublic;

    [STAThread]
    public static void Main(string[] args)
    {
        string player = args[0], output = args[1];
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Type windowType = Assembly.LoadFrom(Path.Combine(player, "FlappyDrone.exe")).GetType("GameWindow", true);
        string menu = Path.Combine(player, "menu.png");
        byte[] packaged = File.ReadAllBytes(menu);
        try
        {
            CheckLaunch(windowType, player, Path.Combine(output, "normal"), true);
            File.Delete(menu);
            CheckLaunch(windowType, player, Path.Combine(output, "missing"), false, output);

            var broken = new byte[24];
            Buffer.BlockCopy(packaged, 0, broken, 0, broken.Length);
            File.WriteAllBytes(menu, broken);
            CheckLaunch(windowType, player, Path.Combine(output, "corrupt"), false);

            var oversized = (byte[])packaged.Clone();
            oversized[16] = 0x7f;
            File.WriteAllBytes(menu, oversized);
            CheckLaunch(windowType, player, Path.Combine(output, "oversized"), false);

            using (var reduced = new Bitmap(160, 80))
            {
                using (var g = Graphics.FromImage(reduced)) g.Clear(Color.SlateBlue);
                reduced.Save(menu, ImageFormat.Png);
            }
            CheckLaunch(windowType, player, Path.Combine(output, "constrained"), true);

            File.Delete(menu);
            string scores = Path.Combine(output, "fallback-scores");
            Directory.CreateDirectory(scores);
            string rejected = Path.Combine(scores, "endless-best.dat");
            File.WriteAllText(rejected, "broken score fixture");
            using (var window = (Form)Activator.CreateInstance(windowType, player, scores))
            {
                Require(State(window) == "ScoreLocked", "Rejected score did not open recovery without the menu image.");
                Render(window, Path.Combine(output, "Windows-score-lock-fallback.png"));
                Invoke(window, "Accept", null);
                Require(State(window) == "ConfirmScoreReset", "Could not select score reset without the menu image.");
                Invoke(window, "Back", null);
                Require(State(window) == "ScoreLocked", "Could not cancel score reset without the menu image.");
                Invoke(window, "Accept", null);
                Invoke(window, "Accept", null);
                Require(State(window) == "Title", "Could not reset the score without the menu image.");
            }
        }
        finally { File.WriteAllBytes(menu, packaged); }

        Console.WriteLine("Packaged Windows cold-start passed: normal, missing, corrupt, oversized and reduced artwork, focus-loss pause/resume, and score reset with fallback art.");
    }

    private static void CheckLaunch(Type windowType, string player, string state, bool hasArt, string capture = null)
    {
        using (var window = (Form)Activator.CreateInstance(windowType, player, state))
        {
            Require((windowType.GetField("title", Fields).GetValue(window) != null) == hasArt,
                "Unexpected title art result for " + Path.GetFileName(state) + ".");
            Require(State(window) == "Title", "The game did not cold-start into the title.");
            Render(window, capture == null ? null : Path.Combine(capture, "Windows-menu-fallback.png"));
            Invoke(window, "Accept", null);
            Require(State(window) == "Playing", "The title did not accept a start action.");
            Render(window);
            Invoke(window, "OnDeactivate", new object[] { EventArgs.Empty });
            Require(State(window) == "Paused", "Losing focus did not pause flight.");
            Invoke(window, "OnActivated", new object[] { EventArgs.Empty });
            Require(State(window) == "Paused", "Regaining focus resumed flight without the user.");
            Invoke(window, "Accept", null);
            Require(State(window) == "Playing", "Could not resume flight after regaining focus.");
        }
    }

    private static void Render(Form window, string path = null)
    {
        using (var bitmap = new Bitmap(window.ClientSize.Width, window.ClientSize.Height))
        using (var graphics = Graphics.FromImage(bitmap))
        using (var paint = new PaintEventArgs(graphics, window.ClientRectangle))
        {
            Invoke(window, "OnPaint", new object[] { paint });
            Require(bitmap.GetPixel(bitmap.Width / 2, bitmap.Height / 2).A == 255, "The viewport did not paint.");
            if (path != null) bitmap.Save(path, ImageFormat.Png);
        }
    }

    private static string State(Form window)
    {
        return window.GetType().GetField("screen", Fields).GetValue(window).ToString();
    }

    private static void Invoke(Form window, string method, object[] arguments)
    {
        window.GetType().GetMethod(method, Fields).Invoke(window, arguments);
    }

    private static void Require(bool condition, string message)
    {
        if (!condition) throw new InvalidOperationException(message);
    }
}
