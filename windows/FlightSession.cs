using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

internal sealed class FlightSession : IDisposable
{
    private const string LuaLibrary = "lua53.dll";
    private const CallingConvention LuaCallingConvention = CallingConvention.Cdecl;
    private const string Bridge = @"
local cabinet, host = windowsCabinet, windowsHost
assert(type(cabinet) == 'table' and cabinet.api == 1 and cabinet.id == 'flappy-drone',
    'The packaged Flappy Drone cabinet is incompatible.')
local input = {x = 0, y = 0, throttle = 0.5, action = false}
local run
function windows_reset(seed)
    run = cabinet.new(host, seed)
end
function windows_step(throttle)
    input.y, input.throttle = throttle * 2 - 1, throttle
    local _, score, finished = run:step(1 / 60, input)
    return score, finished
end
function windows_draw()
    run:draw()
end";

    private readonly List<LuaFunction> callbacks = new List<LuaFunction>();
    private readonly SolidBrush brush = new SolidBrush(Color.Black);
    private readonly Pen pen = new Pen(Color.Black);
    private readonly Font small = new Font("Segoe UI", 11, FontStyle.Regular, GraphicsUnit.Pixel);
    private readonly Font normal = new Font("Segoe UI", 14, FontStyle.Bold, GraphicsUnit.Pixel);
    private readonly Font heading = new Font("Segoe UI", 22, FontStyle.Bold, GraphicsUnit.Pixel);
    private readonly StringFormat textFormat = StringFormat.GenericTypographic;
    private IntPtr lua;
    private Graphics target;
    private Exception callbackError;

    public int Score { get; private set; }
    public bool Finished { get; private set; }
    public event Action<string> Cue;

    public FlightSession(string cabinetDirectory)
    {
        try
        {
            lua = luaL_newstate();
            if (lua == IntPtr.Zero) throw new InvalidOperationException("Could not start the Flappy Drone engine.");
            luaL_openlibs(lua);
            lua_createtable(lua, 0, 5);
            Bind("fill", Fill);
            Bind("line", Line);
            Bind("text", Text);
            Bind("measure", Measure);
            Bind("play", Play);
            lua_setglobal(lua, "windowsHost");

            RunChunk(File.ReadAllBytes(Path.Combine(cabinetDirectory, "arcade.lua")), "@arcade.lua", 1);
            lua_setglobal(lua, "windowsCabinet");
            RunChunk(Encoding.UTF8.GetBytes(Bridge), "=Flappy Drone Windows", 0);
            Reset(1);
        }
        catch
        {
            Dispose();
            throw;
        }
    }

    public void Reset(int seed)
    {
        lua_getglobal(lua, "windows_reset");
        lua_pushinteger(lua, seed);
        Call(1, 0);
        Score = 0;
        Finished = false;
    }

    public void Step(double throttle)
    {
        if (Finished) return;
        if (double.IsNaN(throttle)) throttle = 0.5;
        lua_getglobal(lua, "windows_step");
        lua_pushnumber(lua, Math.Max(0, Math.Min(1, throttle)));
        Call(1, 2);
        Score = (int)Number(-2);
        Finished = lua_toboolean(lua, -1) != 0;
        lua_settop(lua, 0);
    }

    public void Draw(Graphics graphics)
    {
        target = graphics;
        try
        {
            lua_getglobal(lua, "windows_draw");
            Call(0, 0);
        }
        finally
        {
            target = null;
        }
    }

    private int Fill()
    {
        brush.Color = Paint(5);
        target.FillRectangle(brush, Position(1), Position(2), Position(3), Position(4));
        return 0;
    }

    private int Line()
    {
        pen.Color = Paint(5);
        target.DrawLine(pen, Position(1), Position(2), Position(3), Position(4));
        return 0;
    }

    private int Text()
    {
        brush.Color = Paint(4);
        target.DrawString(ReadString(3), Typeface(ReadString(5)), brush,
            new PointF(Position(1), Position(2)), textFormat);
        return 0;
    }

    private int Measure()
    {
        float width = target.MeasureString(ReadString(1), Typeface(ReadString(2)), int.MaxValue, textFormat).Width;
        lua_pushnumber(lua, Math.Ceiling(width));
        return 1;
    }

    private int Play()
    {
        var playCue = Cue;
        if (playCue != null) playCue(ReadString(1));
        return 0;
    }

    private double Number(int index) { return lua_tonumberx(lua, index, IntPtr.Zero); }
    private float Position(int index) { return (float)Number(index); }
    private Color Paint(int index) { return Color.FromArgb(unchecked((int)0xff000000) | (int)Number(index)); }
    private Font Typeface(string size) { return size == "small" ? small : size == "heading" ? heading : normal; }

    private string ReadString(int index)
    {
        UIntPtr size;
        IntPtr pointer = lua_tolstring(lua, index, out size);
        if (pointer == IntPtr.Zero) return string.Empty;
        var utf8 = new byte[checked((int)size.ToUInt64())];
        Marshal.Copy(pointer, utf8, 0, utf8.Length);
        return Encoding.UTF8.GetString(utf8);
    }

    private void Bind(string name, Func<int> callback)
    {
        LuaFunction entry = delegate
        {
            try { return callback(); }
            catch (Exception error)
            {
                if (callbackError == null) callbackError = error;
                return 0;
            }
        };
        callbacks.Add(entry);
        lua_pushcclosure(lua, entry, 0);
        lua_setfield(lua, -2, name);
    }

    private void RunChunk(byte[] source, string name, int results)
    {
        Check(luaL_loadbufferx(lua, source, new UIntPtr((uint)source.Length), name, "t"));
        Call(0, results);
    }

    private void Call(int arguments, int results)
    {
        Check(lua_pcallk(lua, arguments, results, 0, IntPtr.Zero, IntPtr.Zero));
    }

    private void Check(int status)
    {
        if (status == 0 && callbackError == null) return;
        var error = callbackError;
        callbackError = null;
        string message = error == null ? ReadString(-1) : error.Message;
        lua_settop(lua, 0);
        throw new InvalidOperationException(message, error);
    }

    public void Dispose()
    {
        if (lua != IntPtr.Zero)
        {
            lua_close(lua);
            lua = IntPtr.Zero;
        }
        textFormat.Dispose();
        heading.Dispose();
        normal.Dispose();
        small.Dispose();
        pen.Dispose();
        brush.Dispose();
    }

    [UnmanagedFunctionPointer(LuaCallingConvention)]
    private delegate int LuaFunction(IntPtr state);

    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern IntPtr luaL_newstate();
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void luaL_openlibs(IntPtr state);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_close(IntPtr state);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern int luaL_loadbufferx(IntPtr state, byte[] source, UIntPtr length, string name, string mode);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern int lua_pcallk(IntPtr state, int arguments, int results, int error, IntPtr context, IntPtr continuation);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_createtable(IntPtr state, int array, int fields);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_setfield(IntPtr state, int index, string name);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern int lua_getglobal(IntPtr state, string name);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_setglobal(IntPtr state, string name);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_settop(IntPtr state, int index);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_pushcclosure(IntPtr state, LuaFunction function, int upvalues);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_pushinteger(IntPtr state, long value);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern void lua_pushnumber(IntPtr state, double value);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern double lua_tonumberx(IntPtr state, int index, IntPtr isNumber);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern int lua_toboolean(IntPtr state, int index);
    [DllImport(LuaLibrary, CallingConvention = LuaCallingConvention)] private static extern IntPtr lua_tolstring(IntPtr state, int index, out UIntPtr length);
}
