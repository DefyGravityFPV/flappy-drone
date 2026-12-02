using System;
using System.Globalization;
using System.IO;
using System.Security;
using System.Security.Cryptography;
using System.Text;

internal sealed class DesktopBest
{
    private const int Maximum = 1000000;
    private const int MaximumFileBytes = 4096;
    private const string Header = "FLAPPY-DRONE-BEST-1\nflappy-drone\nendless\n";
    private static readonly UTF8Encoding Utf8 = new UTF8Encoding(false, true);
    private static readonly byte[] Entropy = Encoding.ASCII.GetBytes("flappy-drone/windows/local-best/v1");
    private readonly string directory;
    private readonly string primary;
    private readonly string backup;
    private Guid generation;

    public int Best { get; private set; }
    public bool Locked { get; private set; }

    public DesktopBest(string directory)
    {
        this.directory = Path.GetFullPath(directory);
        primary = Path.Combine(this.directory, "endless-best.dat");
        backup = Path.Combine(this.directory, "endless-best-backup.dat");
        Transact(Load);
    }

    public bool Save(int score)
    {
        if (Locked || score < 0 || score > Maximum) return false;
        return Transact(delegate
        {
            Record current;
            if (Read(primary, out current) != FileState.Verified || current.Generation != generation)
                return Lock();
            if (score <= current.Score) return Accept(current);
            var next = new Record(current.Generation, score);
            Write(next, true, backup);
            return Accept(next);
        });
    }

    public bool Reset()
    {
        if (!Locked) return false;
        return Transact(delegate
        {
            Record ignored;
            var current = Read(primary, out ignored);
            var previous = Read(backup, out ignored);
            if (!CanArchive(current) || !CanArchive(previous)) return false;
            string suffix = ArchiveSuffix();
            if (previous == FileState.Rejected) File.Move(backup, backup + suffix);
            if (current == FileState.Rejected) File.Move(primary, primary + suffix);
            return Initialize();
        });
    }

    private bool Load()
    {
        Record current, previous;
        var currentState = Read(primary, out current);
        if (currentState == FileState.Verified) return Accept(current);
        if (currentState == FileState.Unavailable) return Lock();

        var previousState = Read(backup, out previous);
        if (previousState == FileState.Verified)
        {
            // Recover from the verified backup and retain both the backup and the rejected primary.
            bool rejectedPrimary = currentState == FileState.Rejected;
            Write(previous, rejectedPrimary, rejectedPrimary ? primary + ArchiveSuffix() : null);
            return Accept(previous);
        }
        if (currentState == FileState.Missing && previousState == FileState.Missing) return Initialize();
        return Lock();
    }

    private bool Initialize()
    {
        var initial = new Record(Guid.NewGuid(), 0);
        Write(initial, false, null);
        return Accept(initial);
    }

    private bool Transact(Func<bool> operation)
    {
        try
        {
            Directory.CreateDirectory(directory);
            // All app processes share this lease so a staged write never replaces a newer result.
            using (new FileStream(Path.Combine(directory, "endless-best.lock"), FileMode.OpenOrCreate,
                FileAccess.ReadWrite, FileShare.None))
            {
                return operation();
            }
        }
        catch (IOException) { return Lock(); }
        catch (UnauthorizedAccessException) { return Lock(); }
        catch (CryptographicException) { return Lock(); }
        catch (SecurityException) { return Lock(); }
    }

    private bool Accept(Record record)
    {
        generation = record.Generation;
        Best = record.Score;
        Locked = false;
        return true;
    }

    private bool Lock()
    {
        generation = Guid.Empty;
        Best = 0;
        Locked = true;
        return false;
    }

    private void Write(Record record, bool replacing, string retainedPath)
    {
        string staged = primary + ".tmp-" + Guid.NewGuid().ToString("N");
        try
        {
            byte[] sealedRecord = ProtectedData.Protect(Utf8.GetBytes(Serialize(record)), Entropy, DataProtectionScope.CurrentUser);
            using (var file = new FileStream(staged, FileMode.CreateNew, FileAccess.Write, FileShare.None,
                4096, FileOptions.WriteThrough))
            {
                file.Write(sealedRecord, 0, sealedRecord.Length);
                file.Flush(true);
            }
            Record verified;
            if (Read(staged, out verified) != FileState.Verified || verified.Generation != record.Generation
                || verified.Score != record.Score)
                throw new IOException("The staged best score could not be verified.");

            if (replacing) File.Replace(staged, primary, retainedPath);
            else File.Move(staged, primary);
        }
        finally
        {
            try { File.Delete(staged); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }
    }

    private static FileState Read(string path, out Record record)
    {
        record = null;
        try
        {
            byte[] sealedRecord;
            using (var file = File.Open(path, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                long size = file.Length;
                if (size < 1 || size > MaximumFileBytes) return FileState.Rejected;
                sealedRecord = new byte[(int)size];
                int offset = 0;
                while (offset < sealedRecord.Length)
                {
                    int count = file.Read(sealedRecord, offset, sealedRecord.Length - offset);
                    if (count == 0) return FileState.Unavailable;
                    offset += count;
                }
            }

            string contents = Utf8.GetString(ProtectedData.Unprotect(sealedRecord, Entropy, DataProtectionScope.CurrentUser));
            if (!contents.StartsWith(Header, StringComparison.Ordinal)) return FileState.Rejected;
            string[] fields = contents.Substring(Header.Length).Split('\n');
            Guid parsedGeneration;
            int score;
            if (fields.Length != 3 || !Guid.TryParseExact(fields[0], "N", out parsedGeneration) || parsedGeneration == Guid.Empty
                || !int.TryParse(fields[1], NumberStyles.None, CultureInfo.InvariantCulture, out score) || score > Maximum)
                return FileState.Rejected;
            var candidate = new Record(parsedGeneration, score);
            if (contents != Serialize(candidate)) return FileState.Rejected;
            record = candidate;
            return FileState.Verified;
        }
        catch (FileNotFoundException) { return FileState.Missing; }
        catch (DirectoryNotFoundException) { return FileState.Missing; }
        catch (CryptographicException) { return FileState.Rejected; }
        catch (DecoderFallbackException) { return FileState.Rejected; }
        catch (IOException) { return FileState.Unavailable; }
        catch (UnauthorizedAccessException) { return FileState.Unavailable; }
        catch (SecurityException) { return FileState.Unavailable; }
    }

    private static string ArchiveSuffix() { return ".rejected-" + Guid.NewGuid().ToString("N"); }
    private static bool CanArchive(FileState state) { return state == FileState.Missing || state == FileState.Rejected; }
    private static string Serialize(Record record)
    {
        return Header + record.Generation.ToString("N") + "\n" + record.Score.ToString(CultureInfo.InvariantCulture) + "\n";
    }

    private enum FileState { Missing, Rejected, Unavailable, Verified }

    private sealed class Record
    {
        public readonly Guid Generation;
        public readonly int Score;

        public Record(Guid generation, int score)
        {
            Generation = generation;
            Score = score;
        }
    }
}
