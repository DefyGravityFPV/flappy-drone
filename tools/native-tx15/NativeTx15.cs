// SPDX-License-Identifier: MIT
// Native host adapted from Ultra Dot, copyright (c) 2026 Ultra Dot contributors. See LICENSE.
using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;

// Host the validated Companion TX15 DLL without QtGui, a window, or OS input.
// These C++ exports and object layouts are specific to the DLL hashes in the launcher.
public sealed partial class FlappyDroneNativeTx15
{
    private const string Qt = "Qt6Core.dll";
    private const string Sim = "libedgetx-tx15-simulator.dll";
    private const string Sdl = "SDL2.dll";
    private const string LegacyBest = "FD1 83\n";
    private const int Width = 480, Height = 320;
    private const int StripWidth = Width, StripHeight = 16, MenuStrips = Height / StripHeight, MenuPaintMilliseconds = 1100;
    private const int PracticeX = 68, PracticeTop = 103, PracticeBottom = 269, ArtworkProbeX = 150;
    private const int DroneMarker = 0x5E57; // 0x5DC8B9 in the RGB565 framebuffer.
    private const int SdlAudio = 0x10;
    private const byte Sf = 5, LeftVertical = 1, Rtn = 1, Ok = 2, PageNext = 4;
    private static bool hostUsed;

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true, ExactSpelling = true)]
    private static extern IntPtr LoadLibraryExW(string path, IntPtr unused, uint flags);

    [DllImport(Sdl, CallingConvention = CallingConvention.Cdecl, EntryPoint = "SDL_setenv")]
    private static extern int SdlEnv(string name, [MarshalAs(UnmanagedType.LPUTF8Str)] string value, int overwrite);
    [DllImport(Sdl, CallingConvention = CallingConvention.Cdecl, EntryPoint = "SDL_InitSubSystem")]
    private static extern int SdlInit(int flags);
    [DllImport(Sdl, CallingConvention = CallingConvention.Cdecl, EntryPoint = "SDL_QuitSubSystem")]
    private static extern void SdlQuit(int flags);

    [DllImport(Qt, EntryPoint = "??0QCoreApplication@@QEAA@AEAHPEAPEADH@Z")]
    private static extern IntPtr AppNew(IntPtr app, ref int argc, IntPtr argv, int flags);
    [DllImport(Qt, EntryPoint = "??1QCoreApplication@@UEAA@XZ")]
    private static extern void AppFree(IntPtr app);
    [DllImport(Qt, EntryPoint = "?processEvents@QCoreApplication@@SAXV?$QFlags@W4ProcessEventsFlag@QEventLoop@@@@@Z")]
    private static extern void ProcessEvents(int flags);
    [DllImport(Qt, EntryPoint = "?fromWCharArray@QString@@SA?AV1@PEB_W_J@Z")]
    private static extern IntPtr StringFromWide(IntPtr result, [MarshalAs(UnmanagedType.LPWStr)] string chars, long length);
    [DllImport(Qt, EntryPoint = "??1QString@@QEAA@XZ")]
    private static extern void StringFree(IntPtr value);
    [DllImport(Qt, EntryPoint = "?connect@QObject@@SA?AVConnection@QMetaObject@@PEBV1@PEBD01W4ConnectionType@Qt@@@Z")]
    private static extern IntPtr Connect(IntPtr result, IntPtr sender, string signal, IntPtr receiver, string slot, int type);
    [DllImport(Qt, EntryPoint = "??1Connection@QMetaObject@@QEAA@XZ")]
    private static extern void ConnectionFree(IntPtr connection);

    [DllImport(Sim, EntryPoint = "??0OpenTxSimulator@@QEAA@XZ")]
    private static extern IntPtr SimNew(IntPtr sim);
    [DllImport(Sim, EntryPoint = "??1OpenTxSimulator@@UEAA@XZ")]
    private static extern void SimFree(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?init@OpenTxSimulator@@UEAAXXZ")]
    private static extern void Init(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?setSdPath@OpenTxSimulator@@UEAAXAEBVQString@@0@Z")]
    private static extern void SetPath(IntPtr sim, IntPtr sdPath, IntPtr settingsPath);
    [DllImport(Sim, EntryPoint = "?start@OpenTxSimulator@@UEAAXPEBD_N@Z")]
    private static extern void Start(IntPtr sim, IntPtr filename, [MarshalAs(UnmanagedType.I1)] bool tests);
    [DllImport(Sim, EntryPoint = "?stop@OpenTxSimulator@@UEAAXXZ")]
    private static extern void Stop(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?isRunning@OpenTxSimulator@@UEAA_NXZ")]
    [return: MarshalAs(UnmanagedType.I1)]
    private static extern bool IsRunning(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?getLcd@OpenTxSimulator@@UEAAPEAEXZ")]
    private static extern IntPtr GetLcd(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?setAnalogValue@OpenTxSimulator@@UEAAXEF@Z")]
    private static extern void SetAnalog(IntPtr sim, byte axis, short value);
    [DllImport(Sim, EntryPoint = "?setSwitch@OpenTxSimulator@@UEAAXEC@Z")]
    private static extern void SetSwitch(IntPtr sim, byte index, sbyte value);
    [DllImport(Sim, EntryPoint = "?touchEvent@OpenTxSimulator@@UEAAXHHH@Z")]
    private static extern void TouchEvent(IntPtr sim, int type, int x, int y);

    [DllImport(Sim, EntryPoint = "?setKey@OpenTxSimulator@@UEAAXE_N@Z")]
    private static extern void SetKey(IntPtr sim, byte key, [MarshalAs(UnmanagedType.I1)] bool state);

    private byte[] frame = new byte[Width * Height * 2];
    private byte[] sample = new byte[Width * Height * 2];
    private int updates;

    public static void Run(string binPath, string sdPath, string outputPath, bool missingMenuStrip,
        bool recordPlaythrough = false, bool missingPlayfield = false, bool scoreReset = false)
    {
        if (hostUsed) throw new InvalidOperationException("Start a fresh PowerShell process for each simulator run.");
        hostUsed = true;
        foreach (string library in new[] { Qt, Sdl, Sim })
        {
            if (LoadLibraryExW(Path.Combine(binPath, library), IntPtr.Zero, 0x1100) == IntPtr.Zero)
                throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not load " + library);
        }

        if (recordPlaythrough && SdlEnv("SDL_DISKAUDIOFILE", Path.Combine(outputPath, "sim-audio.pcm"), 1) != 0)
            throw new InvalidOperationException("Could not set the SDL audio capture path.");
        SdlEnv("SDL_AUDIODRIVER", recordPlaythrough ? "disk" : "dummy", 1);
        SdlEnv("SDL_VIDEODRIVER", "dummy", 1);
        if (SdlInit(SdlAudio) != 0)
            throw new InvalidOperationException("Could not initialize SDL audio.");

        IntPtr app = Allocate(2048), sim = Allocate(8192), argv = Allocate(16);
        IntPtr arg0 = Marshal.StringToHGlobalAnsi("flappy-drone-native-tx15");
        Marshal.WriteIntPtr(argv, arg0);
        int argc = 1;
        AppNew(app, ref argc, argv, 0);
        SimNew(sim);
        try
        {
            if (scoreReset) SeedLegacyBest(sdPath);
            ConnectLcd(sim);
            SetSdDirectory(sim, sdPath);
            Init(sim);
            var sessionClock = Stopwatch.StartNew();
            Start(sim, IntPtr.Zero, false);
            if (!IsRunning(sim))
                throw new InvalidOperationException("The TX15 simulator did not start.");

            var host = new FlappyDroneNativeTx15();
            if (recordPlaythrough)
                host.RecordPlaythrough(sim, sdPath, outputPath, sessionClock);
            else if (scoreReset)
                host.ExerciseScoreReset(sim, sdPath, outputPath);
            else
                host.Exercise(sim, sdPath, outputPath, missingMenuStrip, missingPlayfield);
        }
        finally
        {
            if (IsRunning(sim)) Stop(sim);
            SimFree(sim);
            AppFree(app);
            foreach (IntPtr allocation in new[] { app, sim, argv, arg0 }) Marshal.FreeHGlobal(allocation);
            SdlQuit(SdlAudio);
        }
    }

    private static IntPtr Allocate(int length)
    {
        IntPtr result = Marshal.AllocHGlobal(length);
        Marshal.Copy(new byte[length], 0, result, length);
        return result;
    }

    private static void SetSdDirectory(IntPtr sim, string path)
    {
        IntPtr native = Allocate(32);
        StringFromWide(native, path, path.Length);
        try { SetPath(sim, native, native); }
        finally
        {
            StringFree(native);
            Marshal.FreeHGlobal(native);
        }
    }

    private static void ConnectLcd(IntPtr sim)
    {
        IntPtr connection = Allocate(16);
        Connect(connection, sim, "2lcdChange(bool)", sim, "1lcdFlushed()", 1);
        bool connected = Marshal.ReadIntPtr(connection) != IntPtr.Zero;
        ConnectionFree(connection);
        Marshal.FreeHGlobal(connection);
        if (!connected) throw new InvalidOperationException("Could not connect the LCD flush acknowledgement.");
    }

    private void OpenGame(IntPtr sim, string appsCapturePath = null)
    {
        Pump(sim, 2500);
        SetSwitch(sim, Sf, -1);
        SetAnalog(sim, LeftVertical, 0);
        Tap(sim, 22, 18);   // Home screen menu.
        Tap(sim, 357, 70);  // Tools.
        Tap(sim, 42, 149);  // Apps.
        if (appsCapturePath != null) Save(appsCapturePath);
        Tap(sim, 80, 73);   // Only installed tool in the isolated SD.
    }

    private void Exercise(IntPtr sim, string sdPath, string outputPath, bool missingMenuStrip, bool missingPlayfield)
    {
        OpenGame(sim, Path.Combine(outputPath, "apps.bmp"));
        VerifyMenu(sim, sdPath, missingMenuStrip);
        Save(Path.Combine(outputPath, missingMenuStrip ? "fallback.bmp" : "ready.bmp"));
        Require(IsReadyScreen(), "The game did not open on its ready screen.");
        int readyArtwork = Fingerprint(ArtworkProbeX, 0, Width - ArtworkProbeX, Height);
        int center = PracticeDroneY();
        var idleSprite = ReadPracticeSprite();
        var materials = new FixtureMaterials(Path.Combine(sdPath, "SCRIPTS", "FlappyDrone", "materials.lua"));
        Require(Math.Abs(center - (PracticeTop + PracticeBottom) / 2) <= 5,
            $"The idle practice drone was not centered (y={center}).");
        VerifyRotorAnimation(sim);

        PressKey(sim, PageNext);
        Require(HasColor(35, 110, 0x85E5D1), "PAGE> did not open Credits from the title.");
        Save(Path.Combine(outputPath, "credits.bmp"));
        PressRtn(sim);
        Pump(sim, MenuPaintMilliseconds);
        Require(IsReadyScreen() && readyArtwork == Fingerprint(ArtworkProbeX, 0, Width - ArtworkProbeX, Height),
            "RTN did not restore the title artwork after Credits.");
        Console.WriteLine("PAGE> opened Credits and RTN restored the title screen.");

        SetAnalog(sim, LeftVertical, 330);
        Pump(sim, 200);
        var climbingSprite = ReadPracticeSprite();
        Save(Path.Combine(outputPath, "practice-up.bmp"));
        Pump(sim, 320);
        int raised = PracticeDroneY();
        SetAnalog(sim, LeftVertical, -330);
        Pump(sim, 200);
        var divingSprite = ReadPracticeSprite();
        Save(Path.Combine(outputPath, "practice-down.bmp"));
        Pump(sim, 420);
        int lowered = PracticeDroneY();
        Require(raised < center - 15 && raised >= PracticeTop && lowered > center + 15,
            $"Left vertical gimbal did not climb then dive ({center}, {raised}, {lowered}).");
        Require(idleSprite.Width == 29 && idleSprite.Height == 19 &&
            (climbingSprite.Width, climbingSprite.Height) == (idleSprite.Width, idleSprite.Height) &&
            (divingSprite.Width, divingSprite.Height) == (idleSprite.Width, idleSprite.Height),
            "The sprite changed its visible 29 by 19 footprint across idle, climb and dive.");
        Require(climbingSprite.Body != divingSprite.Body,
            "The practice sprite did not visibly distinguish a climb from a dive.");
        Console.WriteLine("The drone retained a 29 by 19 pixel footprint as its body changed between climb and dive.");
        Require(readyArtwork == Fingerprint(ArtworkProbeX, 0, Width - ArtworkProbeX, Height),
            "The title artwork changed while the player moved the practice drone.");
        SetAnalog(sim, LeftVertical, 0);

        FlipSf(sim);
        Require(!IsReadyScreen() && DroneY() >= 48, "SF did not start play.");
        VerifyPlayfield(sdPath, missingPlayfield);
        VerifyCopperMaterials(sim, materials);
        int emptyBest = BestFingerprint();
        int floorArtwork = Fingerprint(0, PlayfieldBottom, Width, Height - PlayfieldBottom);
        PressRtn(sim);
        Require(HasColor(190, 112, 0xFFCB74), "RTN did not pause.");
        Require(floorArtwork == Fingerprint(0, PlayfieldBottom, Width, Height - PlayfieldBottom),
            "Pause changed the bottom scenery instead of leaving the flight floor clear of controls.");
        Save(Path.Combine(outputPath, "paused.bmp"));
        FlipSf(sim);
        Require(!HasColor(190, 112, 0xFFCB74), "SF did not resume.");
        Console.WriteLine($"Left vertical gimbal moved the ready-screen drone from y={center} to {raised}, then {lowered}. SF started and resumed, and RTN paused.");

        int beforeFrames = updates;
        var timer = Stopwatch.StartNew();
        Pump(sim, 1900);
        int frames = updates - beforeFrames;
        double elapsed = timer.Elapsed.TotalSeconds;
        Save(Path.Combine(outputPath, "play.bmp"));
        Require(frames > 10, "The active playfield did not change enough during the frame sample.");
        Require(!HasColor(190, 85, 0xFF8167) && DroneY() >= 48, "The play capture did not contain an active drone.");
        Console.WriteLine(FormattableString.Invariant(
            $"Gameplay displayed {frames} distinct framebuffer states in {elapsed:F3} s ({frames / elapsed:F2}/s)."));

        timer.Restart();
        while (BestFingerprint() == emptyBest && timer.ElapsedMilliseconds < 3500)
        {
            Require(!HasColor(190, 85, 0xFF8167), "The first gap was not cleared.");
            Pump(sim, 22);
        }
        int oneBest = BestFingerprint();
        Require(oneBest != emptyBest, "Clearing a pipe did not change the best counter.");
        // Capture while the just-cleared pipe and the two upcoming pipes overlap the LCD.
        timer.Restart();
        while (VisiblePipes() < 3 && timer.ElapsedMilliseconds < 400) Pump(sim, 16);
        Save(Path.Combine(outputPath, "play-dense.bmp"));
        Require(VisiblePipes() == 3, "The dense capture did not contain three pipe pairs.");

        // The first gap is centered. The second forces a climb or dive.
        timer.Restart();
        while (!HasColor(190, 85, 0xFF8167) && timer.ElapsedMilliseconds < 2200) Pump(sim, 30);
        Save(Path.Combine(outputPath, "result.bmp"));
        Require(HasColor(190, 85, 0xFF8167), "Holding mid-stick did not crash into the second pipe.");
        string records = Path.Combine(sdPath, "SCRIPTS", "FlappyDrone");
        foreach (string name in new[] { "best-key.dat", "best-head.dat", "best-record-a.dat", "best-record-b.dat" })
        {
            string record = Path.Combine(records, name);
            Require(File.Exists(record) && new FileInfo(record).Length > 0,
                $"The authenticated high-score file {name} is missing or empty.");
        }

        SetAnalog(sim, LeftVertical, 0);
        FlipSf(sim);
        Require(!HasColor(190, 85, 0xFF8167) && DroneY() >= 48, "SF did not retry from the result.");
        PressRtn(sim);
        Require(HasColor(190, 112, 0xFFCB74), "The retried run did not pause.");
        PressRtn(sim);
        Require(!HasColor(190, 112, 0xFFCB74), "RTN did not return to Apps.");
        Save(Path.Combine(outputPath, "after-exit.bmp"));
        Tap(sim, 80, 73);
        VerifyMenu(sim, sdPath, missingMenuStrip);
        Save(Path.Combine(outputPath, "reopened.bmp"));
        Require(IsReadyScreen(), "The same app could not reopen from Apps.");
        PressKey(sim, Ok);
        Require(!IsReadyScreen() && DroneY() >= 48, "OK did not start play.");
        Require(BestFingerprint() == oneBest, "The reopened tool did not reload the saved best.");
        PressRtn(sim);
        PressRtn(sim);
        Console.WriteLine("PASS packaged startup, three-pipe capture, forced second-pipe turn, crash, retry, exit, reopen, persisted best and OK start.");
    }

    private static string LegacyBestPath(string sdPath) => Path.Combine(sdPath, "SCRIPTS", "FlappyDrone", "best-b.dat");

    private static void SeedLegacyBest(string sdPath)
    {
        using var legacy = new StreamWriter(new FileStream(LegacyBestPath(sdPath), FileMode.CreateNew));
        legacy.Write(LegacyBest);
    }

    private void ExerciseScoreReset(IntPtr sim, string sdPath, string outputPath)
    {
        string legacyPath = LegacyBestPath(sdPath);
        string archive = legacyPath + ".rejected-1";
        OpenGame(sim);
        Require(!IsReadyScreen() && HasColor(10, 53, 0x824A38), "The legacy score did not open the lock screen.");
        int blocked = Fingerprint(0, 45, Width, 240);
        Save(Path.Combine(outputPath, "scores-locked.bmp"));
        PressKey(sim, Ok);
        FlipSf(sim);
        Require(Fingerprint(0, 45, Width, 240) == blocked, "A short OK or switch action dismissed the lock.");

        PressKey(sim, Ok, 1200);
        int confirm = Fingerprint(0, 45, Width, 240);
        Require(confirm != blocked && File.ReadAllText(legacyPath) == LegacyBest && !File.Exists(archive),
            "One continuous hold did not stop at confirmation.");
        Save(Path.Combine(outputPath, "score-reset-confirm.bmp"));
        PressKey(sim, Ok);
        int afterShortOk = Fingerprint(0, 45, Width, 240);
        Require(afterShortOk != blocked && !IsReadyScreen() && File.ReadAllText(legacyPath) == LegacyBest
            && !File.Exists(archive), "A short OK unexpectedly left the reset confirmation.");
        PressRtn(sim);
        Require(Fingerprint(0, 45, Width, 240) == blocked && File.ReadAllText(legacyPath) == LegacyBest,
            "RTN did not return to the lock screen and preserve the legacy score.");

        PressKey(sim, Ok, 700);
        PressKey(sim, Ok, 700);
        int finished = Fingerprint(0, 45, Width, 240);
        Require(finished != blocked && finished != confirm && finished != afterShortOk && !IsReadyScreen(),
            "The confirmed reset did not show the completed screen.");
        Require(!File.Exists(legacyPath) && File.ReadAllText(archive) == LegacyBest,
            "The reset did not leave the legacy score intact in the archive.");
        foreach (string slot in new[] { "best-record-a.dat", "best-record-b.dat" })
        {
            string record = File.ReadAllText(Path.Combine(Path.GetDirectoryName(legacyPath), slot));
            Require(Regex.IsMatch(record, @"\AFDSEALED1\nRECORD1 flappy-drone endless 0 0\n[0-9a-f]{64}\n\z"),
                "The reset did not initialize the Endless best to zero in " + slot + ".");
        }
        Save(Path.Combine(outputPath, "score-reset-done.bmp"));
        PressRtn(sim);
        Tap(sim, 80, 73);
        Pump(sim, MenuPaintMilliseconds);
        Require(IsReadyScreen(), "RTN and reopen did not return to the normal title after score reset.");
        PressKey(sim, Ok);
        Require(!IsReadyScreen() && DroneY() >= 48, "OK did not start a new run after the reset.");
        int emptyBest = BestFingerprint();
        var timer = Stopwatch.StartNew();
        while (BestFingerprint() == emptyBest && timer.ElapsedMilliseconds < 5500)
        {
            Require(!HasColor(190, 85, 0xFF8167), "The first gap was not cleared after the reset.");
            Pump(sim, 25);
        }
        int freshBest = BestFingerprint();
        Require(freshBest != emptyBest, "A new clear did not change the reset best counter.");
        timer.Restart();
        while (!HasColor(190, 85, 0xFF8167) && timer.ElapsedMilliseconds < 2500) Pump(sim, 25);
        Require(HasColor(190, 85, 0xFF8167), "A crash was needed to verify saving after the reset.");
        PressRtn(sim);
        Tap(sim, 80, 73);
        Pump(sim, MenuPaintMilliseconds);
        Require(IsReadyScreen(), "The fresh save did not authenticate when the tool reopened.");
        PressKey(sim, Ok);
        Require(!IsReadyScreen() && DroneY() >= 48 && BestFingerprint() == freshBest,
            "The reopened tool did not load the newly earned best.");
        Console.WriteLine("PASS score reset replay: short OK and SF ignored, RTN cancelled, two separate OK holds archived the legacy score and initialized zero, and subsequent play saved and reloaded a new best.");
    }

    private void VerifyMenu(IntPtr sim, string sdPath, bool missingMenuStrip)
    {
        // The launcher paints one strip per callback. Give all 20 strips time to settle.
        Pump(sim, MenuPaintMilliseconds);
        int stripsSeen = 0;
        for (int strip = 0; strip < MenuStrips; strip++)
        {
            // The sixth stripe stops incremental painting. Only the first five can
            // leave stale artwork. Unpainted dark pixels may match the drawn fallback.
            if (missingMenuStrip && strip >= 5) break;
            string path = Path.Combine(sdPath, "SCRIPTS", "FlappyDrone", $"menu-{strip + 1}.bmp");
            var bitmap = new FixtureBitmap(path, StripWidth, StripHeight);

            int matches = 0, checkedPixels = 0, leftEdge = 0, rightEdge = 0;
            const int sampleRows = 3;
            for (int row = 0; row < sampleRows; row++)
            {
                int y = row * (StripHeight - 1) / (sampleRows - 1);
                int screenY = strip * StripHeight + y;
                // The center-right image stays clear of the live labels, preview, and buttons.
                for (int x = 260; x <= 348; x += 8)
                {
                    if (HasColor(x, screenY, bitmap.Color(x, y))) matches++;
                    checkedPixels++;
                }
                if (HasColor(0, screenY, bitmap.Color(0, y))) leftEdge++;
                if (HasColor(Width - 1, screenY, bitmap.Color(Width - 1, y))) rightEdge++;
            }
            bool stripVisible = matches * 100 >= checkedPixels * (missingMenuStrip ? 25 : 95);
            if (stripVisible) stripsSeen++;
            if (!missingMenuStrip)
                Require(leftEdge == sampleRows && rightEdge == sampleRows,
                    $"Menu strip {strip + 1} does not reach both edges of the screen.");
            Console.WriteLine($"Menu strip {strip + 1}: {matches}/{checkedPixels} pixels match, edges {leftEdge}/{sampleRows} and {rightEdge}/{sampleRows}.");
        }
        Require(stripsSeen == (missingMenuStrip ? 0 : MenuStrips), missingMenuStrip
            ? "A missing strip left part of the menu artwork visible instead of showing the fallback."
            : $"The native framebuffer does not contain all {MenuStrips} packaged menu strips.");
    }

    private void VerifyPlayfield(string sdPath, bool missingPlayfield)
    {
        string path = Path.Combine(sdPath, "SCRIPTS", "FlappyDrone", "playfield.bmp");
        if (missingPlayfield)
        {
            Require(!File.Exists(path), "Fallback fixture still contains the playfield bitmap.");
            Console.WriteLine("The procedural playfield started with the bitmap absent.");
            return;
        }

        var bitmap = new FixtureBitmap(path, Width, PlayfieldBottom - PlayfieldTop);
        int samples = 0, matches = 0;
        // Early in round one, the left side is clear of pipes and the drone.
        for (int y = PlayfieldTop + 3; y < PlayfieldBottom; y += 11)
        {
            for (int x = 5; x < DroneLeft; x += 8)
            {
                if (HasColor(x, y, bitmap.Color(x, y - PlayfieldTop))) matches++;
                samples++;
            }
        }
        Require(matches * 100 >= samples * 98,
            $"The generated playfield is not in the native framebuffer ({matches}/{samples} samples match).");
        Console.WriteLine($"Packaged playfield bitmap visible ({matches}/{samples} clean framebuffer samples match).");
    }

    private sealed class FixtureBitmap
    {
        private readonly byte[] bits;
        private readonly int height, offset, stride;

        public FixtureBitmap(string path, int expectedWidth, int expectedHeight)
        {
            bits = File.ReadAllBytes(path);
            Require(bits.Length >= 54, $"Truncated packaged BMP {path}.");
            int width = BitConverter.ToInt32(bits, 18);
            height = BitConverter.ToInt32(bits, 22);
            offset = BitConverter.ToInt32(bits, 10);
            stride = (expectedWidth * 3 + 3) & ~3;
            Require(bits[0] == 'B' && bits[1] == 'M' && width == expectedWidth &&
                (height == expectedHeight || height == -expectedHeight) &&
                BitConverter.ToInt16(bits, 28) == 24 && BitConverter.ToInt32(bits, 30) == 0 &&
                offset >= 54 && offset <= bits.Length - stride * expectedHeight, $"Invalid packaged BMP {path}.");
        }

        public int Color(int x, int y)
        {
            int row = height > 0 ? height - y - 1 : y;
            int i = offset + row * stride + 3 * x;
            return (bits[i + 2] << 16) | (bits[i + 1] << 8) | bits[i];
        }
    }

    private sealed class FixtureMaterials
    {
        public readonly MatchCollection Bands;

        public FixtureMaterials(string path)
        {
            string source = File.ReadAllText(path);
            string pipe = Regex.Match(source, @"\bpipe\s*=\s*\{(.*?)\r?\n\s*\}", RegexOptions.Singleline).Groups[1].Value;
            Bands = Regex.Matches(pipe, @"\{\s*(\d+),\s*(\d+),\s*0x([0-9a-fA-F]{6})\s*\}");
            Require(Bands.Count > 0, "Invalid generated pipe bands in the SD fixture.");
        }
    }

    private void VerifyRotorAnimation(IntPtr sim)
    {
        var first = ReadPracticeSprite();
        var timer = Stopwatch.StartNew();
        while (timer.ElapsedMilliseconds < 400)
        {
            Pump(sim, 19);
            var sample = ReadPracticeSprite();
            Require(sample.Width == 29 && sample.Height == 19, "The rotor animation changed the drone footprint.");
            if (sample.Left == first.Left && sample.Top == first.Top &&
                sample.LeftRotors != first.LeftRotors && sample.RightRotors != first.RightRotors)
            {
                Console.WriteLine("Both sets of rotors animated while the practice drone held position.");
                return;
            }
            if (sample.Left != first.Left || sample.Top != first.Top) first = sample;
        }
        throw new InvalidOperationException("The practice drone held a static rotor image.");
    }

    private void VerifyCopperMaterials(IntPtr sim, FixtureMaterials materials)
    {
        Span<VisibleGap> visible = stackalloc VisibleGap[4];
        var timer = Stopwatch.StartNew();
        while (ReadVisibleGaps(visible) == 0)
        {
            Require(timer.ElapsedMilliseconds < 450, "The opening pipe was not fully visible for the artwork check.");
            Pump(sim, 20);
        }
        int left = visible[0].RightEdge - PipeWidth;
        foreach (Match band in materials.Bands)
        {
            int x = int.Parse(band.Groups[1].Value) + int.Parse(band.Groups[2].Value) / 2;
            int rgb = Convert.ToInt32(band.Groups[3].Value, 16);
            Require(HasColor(left + x, PlayfieldTop, rgb), "The generated copper tones are not on screen.");
        }
        var gap = visible[0];
        Require(HasColor(left + 26, gap.Top - 2, 0x292331) &&
            HasColor(left + 26, gap.Bottom + 1, 0x292331) &&
            HasColor(left + 11, gap.Top - 12, 0xFCD184) &&
            HasColor(left + 11, gap.Bottom + 5, 0xFCD184),
            "The copper collars must show bright steps and a recessed mouth on both sides of the opening.");
        Console.WriteLine($"Both layered copper collars are visible with {materials.Bands.Count} matching shaft bands.");
    }

    private int VisiblePipes()
    {
        Span<VisibleGap> visible = stackalloc VisibleGap[4];
        return ReadVisibleGaps(visible, includeCropped: true);
    }

    private bool IsReadyScreen() => HasColor(20, 280, 0x85E5D1);

    private static void Require(bool passed, string message)
    {
        if (!passed) throw new InvalidOperationException(message);
    }

    private void FlipSf(IntPtr sim)
    {
        SetSwitch(sim, Sf, 1);
        Pump(sim, 180);
        SetSwitch(sim, Sf, -1);
        Pump(sim, 140);
    }

    private void PressRtn(IntPtr sim)
    {
        PressKey(sim, Rtn);
    }

    private void PressKey(IntPtr sim, byte key, int holdMilliseconds = 90)
    {
        SetKey(sim, key, true);
        Pump(sim, holdMilliseconds);
        SetKey(sim, key, false);
        Pump(sim, 235);
    }

    private bool HasColor(int x, int y, int rgb)
    {
        int value = Pixel(x, y);
        return Math.Abs((value >> 11) - (rgb >> 19)) <= 1
            && Math.Abs(((value >> 5) & 63) - ((rgb >> 10) & 63)) <= 1
            && Math.Abs((value & 31) - ((rgb >> 3) & 31)) <= 1;
    }

    private int DroneY() => DroneY(112, 48, 280);

    private int PracticeDroneY() => DroneY(PracticeX, PracticeTop, PracticeBottom);

    private int DroneY(int centerX, int top, int bottom)
    {
        int sum = 0, count = 0;
        for (int y = top; y + 1 < bottom; y++)
        {
            if (!HasDroneMarkerRow(centerX, y) || !HasDroneMarkerRow(centerX, y + 1)) continue;
            count++;
            sum += y + 1;
        }
        return count == 0 ? -1 : sum / count;
    }

    private bool HasDroneMarkerRow(int x, int y) =>
        Pixel(x - 1, y) == DroneMarker && Pixel(x, y) == DroneMarker && Pixel(x + 1, y) == DroneMarker;

    private (int Left, int Top, int Width, int Height, int Body, int LeftRotors, int RightRotors) ReadPracticeSprite()
    {
        int left = Width, right = 0, top = Height, bottom = 0;
        // The black practice well isolates the sprite from the sky and HUD.
        for (int y = PracticeTop + 1; y < PracticeBottom; y++)
        {
            for (int x = PracticeX - 18; x <= PracticeX + 18; x++)
            {
                if (Pixel(x, y) == 0) continue;
                left = Math.Min(left, x);
                right = Math.Max(right, x);
                top = Math.Min(top, y);
                bottom = Math.Max(bottom, y);
            }
        }
        Require(right >= left && bottom >= top, "The practice well did not contain a sprite.");
        int width = right - left + 1, height = bottom - top + 1;
        return (left, top, width, height, Fingerprint(PracticeX - 6, top, 13, height),
            Fingerprint(PracticeX - 14, top, 8, height), Fingerprint(PracticeX + 7, top, 8, height));
    }

    private int BestFingerprint() => Fingerprint(430, 17, 33, 28);

    private int Fingerprint(int left, int top, int width, int height)
    {
        int hash = 0;
        for (int y = top; y < top + height; y++)
            for (int x = left; x < left + width; x++)
                hash = unchecked(hash * 31 + Pixel(x, y));
        return hash;
    }

    private void Tap(IntPtr sim, int x, int y)
    {
        TouchEvent(sim, 1, x, y);
        Pump(sim, 100);
        TouchEvent(sim, 0, x, y);
        Pump(sim, 330);
    }

    private void Pump(IntPtr sim, int milliseconds)
    {
        var timer = Stopwatch.StartNew();
        do
        {
            ProcessEvents(0);
            IntPtr lcd = GetLcd(sim);
            if (lcd != IntPtr.Zero)
            {
                Marshal.Copy(lcd, sample, 0, sample.Length);
                if (!sample.AsSpan().SequenceEqual(frame))
                {
                    var previous = frame;
                    frame = sample;
                    sample = previous;
                    updates++;
                }
            }
            CapturePlaythroughFrame();
            Thread.Sleep(4);
        } while (timer.ElapsedMilliseconds < milliseconds);
    }

    private int Pixel(int x, int y)
    {
        int index = (y * Width + x) * 2;
        return frame[index] | (frame[index + 1] << 8);
    }

    private void Save(string path)
    {
        using var bmp = new BinaryWriter(File.Create(path));
        const int bytes = Width * Height * 3;
        bmp.Write((ushort)0x4d42);
        foreach (int field in new[] { 54 + bytes, 0, 54, 40, Width, -Height }) bmp.Write(field);
        bmp.Write((ushort)1);
        bmp.Write((ushort)24);
        foreach (int field in new[] { 0, bytes, 0, 0, 0, 0 }) bmp.Write(field);

        var rgb = new byte[bytes];
        for (int i = 0, j = 0; i < frame.Length; i += 2, j += 3)
        {
            int value = frame[i] | (frame[i + 1] << 8);
            rgb[j] = (byte)((value & 31) * 255 / 31);
            rgb[j + 1] = (byte)(((value >> 5) & 63) * 255 / 63);
            rgb[j + 2] = (byte)(((value >> 11) & 31) * 255 / 31);
        }
        bmp.Write(rgb);
    }
}
