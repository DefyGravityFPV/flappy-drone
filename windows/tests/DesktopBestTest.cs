using System;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;

internal static class DesktopBestTest
{
    public static int Main(string[] args)
    {
        if (args.Length != 1 || Directory.Exists(args[0]))
            throw new ArgumentException("Pass a new disposable directory for the Windows save check.");
        string directory = args[0];
        string primary = Path.Combine(directory, "endless-best.dat");
        string backup = Path.Combine(directory, "endless-best-backup.dat");
        var best = new DesktopBest(directory);
        Require(!best.Locked && best.Best == 0, "first launch starts at zero");
        Require(best.Save(8) && best.Save(3) && best.Best == 8, "lower scores preserve the verified best");
        Require(best.Save(11) && new DesktopBest(directory).Best == 11, "new best persists");

        byte[] lastBackup = File.ReadAllBytes(backup);
        byte[] damaged = File.ReadAllBytes(primary);
        damaged[damaged.Length / 2] ^= 1;
        File.WriteAllBytes(primary, damaged);
        var recovered = new DesktopBest(directory);
        Require(!recovered.Locked && recovered.Best == 8 && new DesktopBest(directory).Best == 8,
            "verified backup is restored and verified on reopen");
        Require(lastBackup.SequenceEqual(File.ReadAllBytes(backup)) && HasArchive(primary, damaged),
            "backup and rejected primary are preserved during recovery");
        Require(!recovered.Reset(), "a verified score is not reset by the lock-screen action");

        byte[] otherGame = Protect("FLAPPY-DRONE-BEST-1\nanother-game\nendless\n", 83);
        byte[] otherMode = Protect("FLAPPY-DRONE-BEST-1\nflappy-drone\npractice\n", 82);
        File.WriteAllBytes(primary, otherGame);
        File.WriteAllBytes(backup, otherMode);
        var blocked = new DesktopBest(directory);
        Require(blocked.Locked && blocked.Best == 0 && !blocked.Save(99), "unrelated protected scores cannot be used");
        Require(blocked.Reset() && !blocked.Locked && blocked.Best == 0 && HasArchive(primary, otherGame)
            && HasArchive(backup, otherMode) && !File.Exists(backup), "reset verifies zero and preserves rejected data");
        Require(!recovered.Save(100) && blocked.Save(9) && new DesktopBest(directory).Best == 9,
            "a previous session cannot resurrect a score after reset");

        File.WriteAllText(primary, "FD1 99\n");
        File.WriteAllBytes(backup, Protect("FLAPPY-DRONE-BEST-2\nflappy-drone\nendless\n", 81));
        Require(new DesktopBest(directory).Locked, "unsigned and foreign schema records stay locked");

        File.WriteAllBytes(primary, Protect("FLAPPY-DRONE-BEST-1\nflappy-drone\nendless\n", 1000001));
        using (File.Open(primary, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
        {
            var unavailable = new DesktopBest(directory);
            Require(unavailable.Locked && !unavailable.Reset(), "unavailable record stays locked and is not moved");
        }
        Require(new DesktopBest(directory).Locked, "unbounded score stays locked");
        Console.WriteLine("Windows save check passed: DPAPI, validation, backup recovery, archival reset and stale sessions.");
        return 0;
    }

    private static byte[] Protect(string prefix, int score)
    {
        string record = prefix + Guid.NewGuid().ToString("N") + "\n" + score.ToString(CultureInfo.InvariantCulture) + "\n";
        return ProtectedData.Protect(Encoding.UTF8.GetBytes(record),
            Encoding.ASCII.GetBytes("flappy-drone/windows/local-best/v1"), DataProtectionScope.CurrentUser);
    }

    private static bool HasArchive(string path, byte[] content)
    {
        return Directory.GetFiles(Path.GetDirectoryName(path), Path.GetFileName(path) + ".rejected-*")
            .Any(archive => content.SequenceEqual(File.ReadAllBytes(archive)));
    }

    private static void Require(bool condition, string operation)
    {
        if (!condition) throw new InvalidOperationException("Windows save check failed: " + operation + ".");
    }
}
