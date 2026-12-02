using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;

// Uses FreeType/HarfBuzz/FriBidi to shape the shipped text before packing it.
public static class FontRasterizer
{
    private const int Width = 480;
    private const int Height = 20;
    private const int SpaceWidth = 4;
    private const string Latin = "NotoSans-Regular.ttf";
    private const string Ascii = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz/+.:-_<>";
    private static readonly Encoding Utf8 = new UTF8Encoding(false);

    private sealed class Fragment
    {
        public string Font, Value;
        public int Row, Width;
    }

    private sealed class Piece
    {
        public Fragment Fragment;
        public int LeftSpaces, RightSpaces;
    }

    private sealed class Entry
    {
        public string Key;
        public List<Piece>[] Shapes;
    }

    public static void Write(string catalog, string fontCache, string output, string ffmpeg)
    {
        foreach (string path in Directory.GetFiles(catalog, "*.tsv"))
        {
            string code = Path.GetFileNameWithoutExtension(path);
            string[] lines = File.ReadAllLines(path, Utf8);
            if (lines.Length < 2 || lines.Length + Ascii.Length > 192)
                throw new InvalidDataException("Invalid locale catalog: " + code);
            bool rtl = code == "ar" || code == "he";
            string raster = Path.Combine(catalog, code);
            Directory.CreateDirectory(raster);
            var fragments = new Dictionary<string, Fragment>();
            var entries = new List<Entry>();
            foreach (char c in Ascii)
                entries.Add(new Entry { Key = "@" + c, Shapes = new[] { Pieces(c.ToString(), Latin, false, fragments) } });
            for (int i = 1; i < lines.Length; i++)
            {
                int tab = lines[i].IndexOf('\t');
                if (tab < 1) throw new InvalidDataException("Invalid row in " + code);
                string key = lines[i].Substring(0, tab);
                string[] parts = Regex.Split(lines[i].Substring(tab + 1), "%[ds]");
                if (parts.Length > 2 || parts.Length != Regex.Split(key, "%[ds]").Length)
                    throw new InvalidDataException("Invalid format marker in " + code + ": " + key);
                var shapes = new List<Piece>[parts.Length];
                for (int part = 0; part < parts.Length; part++)
                    shapes[part] = Pieces(parts[part], lines[0], rtl, fragments);
                entries.Add(new Entry { Key = key, Shapes = shapes });
            }

            byte[] pixels = Rasterize(raster, fontCache, ffmpeg, fragments.Values);
            using (var data = new MemoryStream())
            using (var writer = new BinaryWriter(data))
            {
                foreach (var entry in entries)
                {
                    byte[] key = Utf8.GetBytes(entry.Key);
                    if (key.Length < 1 || key.Length > 128) throw new InvalidDataException("Invalid label key.");
                    writer.Write((ushort)key.Length);
                    writer.Write((byte)entry.Shapes.Length);
                    writer.Write(key);
                    foreach (var shape in entry.Shapes) WriteShape(writer, pixels, shape);
                }
                if (data.Length > 56 * 1024) throw new InvalidDataException("Locale exceeds the radio pack limit: " + code);
                using (var pack = new BinaryWriter(File.Create(Path.Combine(output, "locale-" + code + ".bin"))))
                {
                    pack.Write(Encoding.ASCII.GetBytes("FDF1"));
                    pack.Write((uint)data.Length);
                    pack.Write((ushort)entries.Count);
                    pack.Write((byte)(rtl ? 1 : 0));
                    pack.Write(data.ToArray());
                }
            }
        }
    }

    private static List<Piece> Pieces(string value, string font, bool rtl, Dictionary<string, Fragment> fragments)
    {
        var matches = Regex.Matches(value, font == Latin ? ".+" : "[\\x20-\\x7e]+|[^\\x20-\\x7e]+");
        var result = new List<Piece>();
        for (int i = 0; i < matches.Count; i++)
        {
            string run = matches[rtl ? matches.Count - i - 1 : i].Value;
            bool ascii = font == Latin || run[0] < 127;
            if (ascii && run.Trim(' ').Length == 0)
            {
                result.Add(new Piece { LeftSpaces = run.Length * SpaceWidth });
                continue;
            }
            string text = ascii ? run.Trim(' ') : run;
            string face = ascii ? Latin : font;
            string id = face + "\0" + text;
            Fragment fragment;
            if (!fragments.TryGetValue(id, out fragment))
            {
                fragment = new Fragment { Value = text, Font = face, Row = fragments.Count };
                fragments.Add(id, fragment);
            }
            int left = ascii ? run.Length - run.TrimStart(' ').Length : 0;
            int right = ascii ? run.Length - run.TrimEnd(' ').Length : 0;
            result.Add(new Piece { Fragment = fragment, LeftSpaces = left * SpaceWidth, RightSpaces = right * SpaceWidth });
        }
        return result;
    }

    private static byte[] Rasterize(string scratch, string fontCache, string ffmpeg, ICollection<Fragment> fragments)
    {
        var usedFonts = new HashSet<string>();
        var filters = new List<string>();
        foreach (var fragment in fragments)
        {
            if (Path.GetFileName(fragment.Font) != fragment.Font ||
                (Path.GetExtension(fragment.Font) != ".ttf" && Path.GetExtension(fragment.Font) != ".otf"))
                throw new InvalidDataException("Invalid font filename: " + fragment.Font);
            if (usedFonts.Add(fragment.Font))
                File.Copy(Path.Combine(fontCache, fragment.Font), Path.Combine(scratch, fragment.Font), true);
            string mask = "text-" + fragment.Row.ToString(CultureInfo.InvariantCulture) + ".txt";
            File.WriteAllText(Path.Combine(scratch, mask), fragment.Value, Utf8);
            filters.Add("drawtext=fontfile=" + fragment.Font + ":textfile=" + mask
                + ":expansion=none:fontsize=15:fontcolor=white:text_shaping=1:y_align=baseline:x=0:y="
                + (fragment.Row * Height + 15).ToString(CultureInfo.InvariantCulture));
        }
        File.WriteAllText(Path.Combine(scratch, "draw.txt"), string.Join(",", filters), Utf8);
        string args = "-hide_banner -loglevel error -y -filter_threads 1 -f lavfi -i color=c=black:s=480x"
            + (fragments.Count * Height).ToString(CultureInfo.InvariantCulture)
            + ":d=1 -/filter:v draw.txt -frames:v 1 -pix_fmt gray -threads 1 -f rawvideo rows.bin";
        var settings = new ProcessStartInfo(ffmpeg, args)
        {
            WorkingDirectory = scratch, UseShellExecute = false, CreateNoWindow = true, RedirectStandardError = true
        };
        using (var process = Process.Start(settings))
        {
            string error = process.StandardError.ReadToEnd();
            process.WaitForExit();
            if (process.ExitCode != 0) throw new InvalidOperationException("FFmpeg could not rasterize locale: " + error);
        }
        byte[] data = File.ReadAllBytes(Path.Combine(scratch, "rows.bin"));
        if (data.Length != Width * Height * fragments.Count) throw new InvalidDataException("Wrong font raster size.");
        foreach (var fragment in fragments)
        {
            for (int y = 0; y < Height; y++)
                for (int x = Width - 1; x >= fragment.Width; x--)
                    if (data[(fragment.Row * Height + y) * Width + x] >= 84)
                    {
                        fragment.Width = x + 1;
                        break;
                    }
            if (fragment.Width == 0 || fragment.Width >= Width - 1)
                throw new InvalidDataException("Missing or oversized font raster: " + fragment.Value);
            fragment.Width++;
        }
        return data;
    }

    private static void WriteShape(BinaryWriter writer, byte[] pixels, List<Piece> shape)
    {
        int width = 0;
        foreach (var piece in shape)
            width += piece.LeftSpaces + piece.RightSpaces + (piece.Fragment == null ? 0 : piece.Fragment.Width);
        if (width > Width) throw new InvalidDataException("Localized label exceeds the LCD width.");
        writer.Write((ushort)width);
        int stride = (width + 7) / 8;
        var packed = new byte[stride * Height];
        int position = 0;
        foreach (var piece in shape)
        {
            position += piece.LeftSpaces;
            if (piece.Fragment != null)
            {
                var fragment = piece.Fragment;
                for (int y = 0; y < Height; y++)
                    for (int x = 0; x < fragment.Width; x++)
                        if (pixels[(fragment.Row * Height + y) * Width + x] >= 84)
                        {
                            int col = position + x;
                            packed[y * stride + col / 8] |= (byte)(128 >> (col % 8));
                        }
                position += fragment.Width;
            }
            position += piece.RightSpaces;
        }
        writer.Write(packed);
    }
}
