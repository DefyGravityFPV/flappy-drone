using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

internal static class RecordWindows
{
    private const int FrameRate = 30, FlightRate = 60, AudioRate = 32000;
    private const BindingFlags Members = BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic;

    [STAThread]
    public static int Main(string[] args)
    {
        try
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            return Record(args[0], args[1], args[2]);
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error);
            return 1;
        }
    }

    private static int Record(string player, string plan, string capture)
    {
        string[] samples = PlanSamples(plan).Split('\n');
        int seed = int.Parse(samples[0], CultureInfo.InvariantCulture);
        var gameAssembly = Assembly.LoadFrom(Path.Combine(player, "FlappyDrone.exe"));
        var formType = gameAssembly.GetType("GameWindow", true);
        using (var window = (Form)Activator.CreateInstance(formType, player, Path.Combine(capture, "progress")))
        using (var bitmap = new Bitmap(window.ClientSize.Width, window.ClientSize.Height, PixelFormat.Format24bppRgb))
        using (var graphics = Graphics.FromImage(bitmap))
        {
            var game = formType.GetField("game", Members).GetValue(window);
            var session = game.GetType();
            var finished = session.GetProperty("Finished", Members);
            var score = session.GetProperty("Score", Members);
            var cueEvent = session.GetEvent("Cue", Members);
            cueEvent.RemoveEventHandler(game, Delegate.CreateDelegate(typeof(Action<string>), window,
                formType.GetMethod("PlayCue", Members)));
            var cues = new List<KeyValuePair<int, string>>();
            int ticks = 0;
            Action<string> onCue = cue => cues.Add(new KeyValuePair<int, string>(ticks, cue));
            cueEvent.AddEventHandler(game, onCue);

            var paint = formType.GetMethod("OnPaint", Members);
            var advance = formType.GetMethod("StepFlight", Members);
            var xbox = formType.GetField("xbox", Members);
            var target = formType.GetField("target", Members);
            var move = gameAssembly.GetType("ControlProfile", true).GetMethod("MoveTarget", BindingFlags.Static | BindingFlags.Public);
            double maxStep = (double)move.Invoke(null, new object[] { 0.5, 0.0, 1.0, 1.0 / FlightRate }) - 0.5;
            if (maxStep <= 0) throw new InvalidOperationException("The Xbox trigger could not raise the target.");
            Action<double> setTrigger = difference => xbox.SetValue(window, Activator.CreateInstance(xbox.FieldType,
                true, Math.Max(0, -difference), Math.Max(0, difference), (ushort)0));
            setTrigger(0);

            int frames = 0;
            Action draw = delegate
            {
                graphics.ResetTransform();
                graphics.ResetClip();
                using (var args = new PaintEventArgs(graphics, window.ClientRectangle)) paint.Invoke(window, new object[] { args });
                bitmap.Save(Path.Combine(capture, "frame-" + frames.ToString("D4", CultureInfo.InvariantCulture) + ".png"), ImageFormat.Png);
                frames++;
            };
            Action<double> step = throttle =>
            {
                double direction = (throttle - (double)target.GetValue(window)) / maxStep;
                setTrigger(Math.Max(-1, Math.Min(1, direction)));
                advance.Invoke(window, null);
                ticks++;
                if (ticks % (FlightRate / FrameRate) == 0) draw();
            };

            for (int frame = 0; frame < FrameRate * 2; frame++) draw();
            ticks = frames * (FlightRate / FrameRate);
            formType.GetMethod("Accept", Members).Invoke(window, null);
            session.GetMethod("Reset", Members).Invoke(game, new object[] { seed });
            foreach (string sample in samples.Skip(1))
            {
                step(double.Parse(sample, CultureInfo.InvariantCulture));
                if ((bool)finished.GetValue(game, null)) break;
            }
            int cleared = (int)score.GetValue(game, null);
            if (cleared < 8 || (bool)finished.GetValue(game, null))
                throw new InvalidOperationException("The planned trigger run ended early after " + cleared + " gaps.");
            for (int remaining = FlightRate * 3; remaining > 0 && !(bool)finished.GetValue(game, null); remaining--) step(1);
            if (!(bool)finished.GetValue(game, null)) throw new InvalidOperationException("The results screen did not open.");
            for (int frame = 0; frame < FrameRate * 3; frame++) draw();

            if (!cues.Any(eventCue => eventCue.Value == "launch") || !cues.Any(eventCue => eventCue.Value == "point")
                || !cues.Any(eventCue => eventCue.Value == "crash"))
                throw new InvalidOperationException("The package did not emit the three expected cue types.");
            WriteAudio(Path.Combine(player, "cabinet", "media"), Path.Combine(capture, "capture.wav"), frames, cues);
            Console.WriteLine("Captured {0} frames, {1} cleared gaps, and {2} original game cues.", frames, score.GetValue(game, null), cues.Count);
        }
        return 0;
    }

    // Run the policy with the player's Lua DLL. The 32-bit radio Lua can choose a different course.
    private static string PlanSamples(string path)
    {
        IntPtr lua = luaL_newstate();
        if (lua == IntPtr.Zero) throw new InvalidOperationException("Could not open the capture policy VM.");
        try
        {
            luaL_openlibs(lua);
            byte[] source = File.ReadAllBytes(path);
            int status = luaL_loadbufferx(lua, source, new UIntPtr((uint)source.Length), "@flight-plan.lua", "t");
            if (status == 0) status = lua_pcallk(lua, 0, 1, 0, IntPtr.Zero, IntPtr.Zero);
            UIntPtr size;
            IntPtr value = lua_tolstring(lua, -1, out size);
            var bytes = new byte[checked((int)size.ToUInt64())];
            if (bytes.Length != 0) Marshal.Copy(value, bytes, 0, bytes.Length);
            string text = Encoding.UTF8.GetString(bytes);
            if (status != 0 || string.IsNullOrEmpty(text)) throw new InvalidOperationException("Flight plan failed: " + text);
            return text;
        }
        finally { lua_close(lua); }
    }

    private const string Lua = "lua53.dll";
    private const CallingConvention Cdecl = CallingConvention.Cdecl;
    [DllImport(Lua, CallingConvention = Cdecl)] private static extern IntPtr luaL_newstate();
    [DllImport(Lua, CallingConvention = Cdecl)] private static extern void luaL_openlibs(IntPtr state);
    [DllImport(Lua, CallingConvention = Cdecl)] private static extern void lua_close(IntPtr state);
    [DllImport(Lua, CallingConvention = Cdecl)] private static extern int luaL_loadbufferx(IntPtr state, byte[] source, UIntPtr length, string name, string mode);
    [DllImport(Lua, CallingConvention = Cdecl)] private static extern int lua_pcallk(IntPtr state, int args, int results, int error, IntPtr context, IntPtr continuation);
    [DllImport(Lua, CallingConvention = Cdecl)] private static extern IntPtr lua_tolstring(IntPtr state, int index, out UIntPtr length);

    private static void WriteAudio(string media, string path, int frames, List<KeyValuePair<int, string>> cues)
    {
        var samples = new int[frames * AudioRate / FrameRate];
        var waveforms = new Dictionary<string, byte[]>();
        foreach (var cue in cues)
        {
            byte[] wave;
            if (!waveforms.TryGetValue(cue.Value, out wave))
            {
                wave = File.ReadAllBytes(Path.Combine(media, cue.Value + ".wav"));
                if (wave.Length <= 44 || (wave.Length & 1) != 0 || BitConverter.ToUInt16(wave, 20) != 1
                    || BitConverter.ToUInt16(wave, 22) != 1 || BitConverter.ToInt32(wave, 24) != AudioRate
                    || BitConverter.ToUInt16(wave, 34) != 16 || BitConverter.ToInt32(wave, 40) != wave.Length - 44)
                    throw new InvalidOperationException("Unexpected waveform for " + cue.Value + ".");
                waveforms.Add(cue.Value, wave);
            }
            int start = (int)((long)cue.Key * AudioRate / FlightRate);
            for (int index = 44; index < wave.Length && start < samples.Length; index += 2, start++)
                samples[start] += BitConverter.ToInt16(wave, index);
        }

        if (!samples.Any(sample => sample != 0)) throw new InvalidOperationException("The captured game soundtrack is silent.");

        using (var writer = new BinaryWriter(File.Create(path)))
        {
            int bytes = samples.Length * 2;
            writer.Write(new[] { (byte)'R', (byte)'I', (byte)'F', (byte)'F' });
            writer.Write(bytes + 36);
            writer.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt "));
            writer.Write(16);
            writer.Write((short)1);
            writer.Write((short)1);
            writer.Write(AudioRate);
            writer.Write(AudioRate * 2);
            writer.Write((short)2);
            writer.Write((short)16);
            writer.Write(System.Text.Encoding.ASCII.GetBytes("data"));
            writer.Write(bytes);
            foreach (int sample in samples) writer.Write((short)Math.Max(short.MinValue, Math.Min(short.MaxValue, sample)));
        }
    }
}
