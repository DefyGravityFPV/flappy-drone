using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;

internal struct XboxSample
{
    public readonly bool Connected, Accept, Back, Up, Down;
    public readonly double LeftTrigger, RightTrigger;

    public XboxSample(bool connected, double left, double right, ushort pressed)
    {
        Connected = connected;
        LeftTrigger = left;
        RightTrigger = right;
        Accept = (pressed & 0x1000) != 0;
        Back = (pressed & (0x2000 | 0x0010)) != 0;
        Up = (pressed & 0x0001) != 0;
        Down = (pressed & 0x0002) != 0;
    }
}

internal sealed class JoystickAxis
{
    public string Id { get; private set; }
    public string Name { get; private set; }
    public double Value { get; private set; }
    public bool HasValue { get; private set; }

    public JoystickAxis(string id, string name)
    {
        Id = id;
        Name = name;
        Value = 0.5;
    }

    internal void SetValue(double value)
    {
        Value = value;
        HasValue = true;
    }
}

internal sealed class JoystickSample
{
    public string Id { get; private set; }
    public string Name { get; private set; }
    public IReadOnlyList<JoystickAxis> Axes { get; private set; }

    public JoystickSample(string id, string name, IList<JoystickAxis> axes)
    {
        Id = id;
        Name = name;
        Axes = new System.Collections.ObjectModel.ReadOnlyCollection<JoystickAxis>(axes);
    }
}

internal sealed class ControllerInput : IDisposable
{
    private const int RawInput = 0x00ff, RawInputDeviceChange = 0x00fe;
    private const uint RawHid = 2, RawInputCommand = 0x10000003;
    private const uint DevicePreparsed = 0x20000005, DeviceName = 0x20000007;
    private const uint DeviceNotify = 0x00002000;
    private const int HidSuccess = 0x00110000;
    private const int HeaderSizeLimit = 1024 * 1024;
    private const ushort GenericDesktop = 0x01;
    private static readonly ushort[] CollectionUsages = { 0x04, 0x05, 0x08 };
    private static readonly uint RawHeaderSize = (uint)Marshal.SizeOf(typeof(RawHeader));
    private static readonly uint RawDeviceSize = (uint)Marshal.SizeOf(typeof(RawDevice));
    private static readonly uint RawDeviceRegistrationSize = (uint)Marshal.SizeOf(typeof(RawDeviceRegistration));
    private readonly Dictionary<IntPtr, HidJoystick> rawDevices = new Dictionary<IntPtr, HidJoystick>();
    private readonly List<JoystickSample> joysticks = new List<JoystickSample>();
    private IntPtr rawBuffer;
    private int rawCapacity;
    private int padSlot = -1;
    private ushort previousButtons;
    private bool xinput = true;
    private bool disposed;

    public ControllerInput()
    {
        Joysticks = joysticks.AsReadOnly();
    }

    public IReadOnlyList<JoystickSample> Joysticks { get; private set; }
    public bool UsbAvailable { get; private set; }

    public XboxSample Poll()
    {
        if (disposed || !xinput) return default(XboxSample);
        try
        {
            XInputState state;
            if (padSlot >= 0 && XInputGetState((uint)padSlot, out state) == 0)
                return ReadXbox(padSlot, state.LeftTrigger, state.RightTrigger, state.Buttons);
            for (int index = 0; index < 4; index++)
            {
                if (index != padSlot && XInputGetState((uint)index, out state) == 0)
                    return ReadXbox(index, state.LeftTrigger, state.RightTrigger, state.Buttons);
            }
        }
        catch (DllNotFoundException) { xinput = false; }
        catch (EntryPointNotFoundException) { xinput = false; }
        return ReadXbox(-1, 0, 0, 0);
    }

    internal XboxSample ReadXbox(int connectedSlot, byte left, byte right, ushort buttons)
    {
        // A held button on a newly connected pad must not start or close a screen.
        ushort pressed = connectedSlot == padSlot ? (ushort)(buttons & ~previousButtons) : (ushort)0;
        padSlot = connectedSlot;
        previousButtons = buttons;
        return connectedSlot < 0 ? default(XboxSample) :
            new XboxSample(true, NormalizeTrigger(left), NormalizeTrigger(right), pressed);
    }

    internal static double NormalizeTrigger(byte value)
    {
        const int deadzone = 12;
        return Math.Max(0, value - deadzone) / (255.0 - deadzone);
    }

    public void Attach(IntPtr windowHandle)
    {
        if (disposed || windowHandle == IntPtr.Zero) return;
        var registrations = new RawDeviceRegistration[CollectionUsages.Length];
        for (int i = 0; i < CollectionUsages.Length; i++)
        {
            registrations[i] = new RawDeviceRegistration
            {
                Page = GenericDesktop,
                Usage = CollectionUsages[i],
                Flags = DeviceNotify,
                Target = windowHandle,
            };
        }
        UsbAvailable = RegisterRawInputDevices(registrations, (uint)registrations.Length, RawDeviceRegistrationSize);
        if (UsbAvailable) DiscoverJoysticks();
        else ClearJoysticks();
    }

    public void ProcessMessage(int message, IntPtr wParam, IntPtr lParam)
    {
        if (disposed || !UsbAvailable) return;
        if (message == RawInputDeviceChange)
        {
            if (wParam.ToInt64() == 1) AddJoystick(lParam);
            else if (wParam.ToInt64() == 2) RemoveJoystick(lParam);
        }
        else if (message == RawInput)
        {
            ReadRawInput(lParam);
        }
    }

    private void DiscoverJoysticks()
    {
        uint count = 0;
        if (GetRawInputDeviceList(null, ref count, RawDeviceSize) != 0 || count > 4096) return;
        if (count == 0) { ClearJoysticks(); return; }
        var devices = new RawDevice[count];
        uint read = GetRawInputDeviceList(devices, ref count, RawDeviceSize);
        if (read == uint.MaxValue || read > devices.Length) return;
        var present = new HashSet<IntPtr>();
        for (int i = 0; i < read; i++)
        {
            if (devices[i].Type != RawHid) continue;
            present.Add(devices[i].Handle);
            AddJoystick(devices[i].Handle);
        }
        var removed = new List<IntPtr>();
        foreach (var handle in rawDevices.Keys)
            if (!present.Contains(handle)) removed.Add(handle);
        foreach (var handle in removed) RemoveJoystick(handle);
    }

    private void AddJoystick(IntPtr handle)
    {
        if (handle == IntPtr.Zero || rawDevices.ContainsKey(handle)) return;
        HidJoystick device = HidJoystick.Open(handle);
        if (device == null) return;
        rawDevices.Add(handle, device);
        joysticks.Add(device.Sample);
        joysticks.Sort(delegate(JoystickSample left, JoystickSample right)
        {
            int order = StringComparer.OrdinalIgnoreCase.Compare(left.Name, right.Name);
            return order == 0 ? StringComparer.Ordinal.Compare(left.Id, right.Id) : order;
        });
    }

    private void RemoveJoystick(IntPtr handle)
    {
        HidJoystick device;
        if (!rawDevices.TryGetValue(handle, out device)) return;
        rawDevices.Remove(handle);
        joysticks.Remove(device.Sample);
        device.Dispose();
    }

    private void ReadRawInput(IntPtr input)
    {
        uint length = 0;
        if (GetRawInputData(input, RawInputCommand, IntPtr.Zero, ref length, RawHeaderSize) != 0 ||
            length < RawHeaderSize + 8 || length > HeaderSizeLimit) return;
        if (length > rawCapacity)
        {
            IntPtr largerBuffer = Marshal.AllocHGlobal((int)length);
            if (rawBuffer != IntPtr.Zero) Marshal.FreeHGlobal(rawBuffer);
            rawBuffer = largerBuffer;
            rawCapacity = (int)length;
        }
        uint read = GetRawInputData(input, RawInputCommand, rawBuffer, ref length, RawHeaderSize);
        if (read != length || read < RawHeaderSize + 8 || read > (uint)rawCapacity || Marshal.ReadInt32(rawBuffer) != RawHid) return;
        IntPtr handle = Marshal.ReadIntPtr(rawBuffer, 8);
        HidJoystick device;
        if (!rawDevices.TryGetValue(handle, out device)) return;
        int stride = Marshal.ReadInt32(rawBuffer, (int)RawHeaderSize);
        int reports = Marshal.ReadInt32(rawBuffer, (int)RawHeaderSize + 4);
        int cursor = (int)RawHeaderSize + 8;
        if (stride != device.InputReportLength || stride <= 0 || reports <= 0 || reports > ((int)read - cursor) / stride) return;
        for (int i = 0; i < reports; i++, cursor += stride)
            device.ReadReport(IntPtr.Add(rawBuffer, cursor));
    }

    internal static double NormalizeAxis(uint bits, int minimum, int maximum, ushort bitSize)
    {
        long value = bits;
        if (minimum < 0)
        {
            // HidP_GetData returns raw unsigned bits, including for signed reports.
            long range = 1L << bitSize;
            value &= range - 1;
            if (value >= range / 2) value -= range;
        }
        return Math.Max(0, Math.Min(1, (value - minimum) / ((double)maximum - minimum)));
    }

    internal static uint PackedAxis(byte[] data, int bitOffset, int bitSize)
    {
        int firstByte = bitOffset / 8;
        int lastByte = (bitOffset + bitSize - 1) / 8;
        ulong packed = 0;
        for (int i = firstByte; i <= lastByte; i++) packed |= (ulong)data[i] << ((i - firstByte) * 8);
        return (uint)((packed >> (bitOffset % 8)) & ((1UL << bitSize) - 1));
    }

    private static string GetDevicePath(IntPtr device)
    {
        uint length = 0;
        if (GetRawInputDeviceInfo(device, DeviceName, IntPtr.Zero, ref length) == uint.MaxValue ||
            length < 2 || length > 4096) return null;
        // One extra character tolerates drivers that report a size excluding the NUL.
        var path = new StringBuilder((int)length + 1);
        length++;
        return GetRawInputDeviceName(device, DeviceName, path, ref length) == uint.MaxValue ? null : path.ToString();
    }

    private static string GetProductName(string path)
    {
        using (SafeFileHandle file = CreateFile(path, 0, 3, IntPtr.Zero, 3, 0, IntPtr.Zero))
        {
            if (file.IsInvalid) return null;
            var product = new StringBuilder(128);
            return HidD_GetProductString(file, product, 256) ? product.ToString().Trim() : null;
        }
    }

    private static string DisplayName(string path, string product)
    {
        if (!string.IsNullOrWhiteSpace(product)) return product;
        if (path.IndexOf("VID_1209&PID_4F54", StringComparison.OrdinalIgnoreCase) >= 0)
            return "EdgeTX radio";
        int vendor = path.IndexOf("VID_", StringComparison.OrdinalIgnoreCase);
        int pid = path.IndexOf("PID_", StringComparison.OrdinalIgnoreCase);
        return vendor >= 0 && pid >= 0 && vendor + 8 <= path.Length && pid + 8 <= path.Length
            ? "USB controller " + path.Substring(vendor + 4, 4) + ":" + path.Substring(pid + 4, 4)
            : "USB controller";
    }

    internal static string AxisName(ushort page, int usage)
    {
        if (page == GenericDesktop)
        {
            switch (usage)
            {
                case 0x30: return "X";
                case 0x31: return "Y";
                case 0x32: return "Z";
                case 0x33: return "X rotation";
                case 0x34: return "Y rotation";
                case 0x35: return "Z rotation";
                case 0x36: return "Slider";
                case 0x37: return "Dial";
                case 0x38: return "Wheel";
            }
        }
        if (page == 0x02)
        {
            switch (usage)
            {
                case 0xb0: return "Aileron";
                case 0xb8: return "Elevator";
                case 0xba: return "Rudder";
                case 0xbb: return "Throttle";
                case 0xc4: return "Accelerator";
                case 0xc5: return "Brake";
                case 0xc8: return "Steering";
            }
        }
        return null;
    }

    public void Dispose()
    {
        if (disposed) return;
        disposed = true;
        UsbAvailable = false;
        ClearJoysticks();
        if (rawBuffer != IntPtr.Zero) Marshal.FreeHGlobal(rawBuffer);
        rawBuffer = IntPtr.Zero;
    }

    private void ClearJoysticks()
    {
        foreach (HidJoystick device in rawDevices.Values) device.Dispose();
        rawDevices.Clear();
        joysticks.Clear();
    }

    private sealed class AxisDescription
    {
        public readonly JoystickAxis Axis;
        public readonly int Minimum, Maximum;
        public readonly ushort Bits;

        public AxisDescription(JoystickAxis axis, HidValueCapability cap)
        {
            Axis = axis;
            Minimum = cap.LogicalMinimum;
            Maximum = cap.LogicalMaximum;
            Bits = cap.BitSize;
        }
    }

    private sealed class HidJoystick : IDisposable
    {
        private readonly AxisDescription[] index;
        private readonly List<AxisGroup> groups;
        private readonly HidData[] data;
        private readonly IntPtr preparsed;
        public readonly JoystickSample Sample;
        public readonly int InputReportLength;

        private HidJoystick(IntPtr preparsed, string path, string displayName, HidCaps caps,
            AxisDescription[] axes, List<AxisGroup> groups, List<JoystickAxis> samples)
        {
            this.preparsed = preparsed;
            index = axes;
            this.groups = groups;
            Sample = new JoystickSample(path, displayName, samples);
            InputReportLength = caps.InputReportByteLength;
            data = new HidData[caps.NumberInputDataIndices];
        }

        public static HidJoystick Open(IntPtr handle)
        {
            string path = GetDevicePath(handle);
            if (string.IsNullOrEmpty(path) || path.IndexOf("IG_", StringComparison.OrdinalIgnoreCase) >= 0) return null;
            uint length = 0;
            if (GetRawInputDeviceInfo(handle, DevicePreparsed, IntPtr.Zero, ref length) == uint.MaxValue ||
                length == 0 || length > HeaderSizeLimit) return null;
            IntPtr descriptor = Marshal.AllocHGlobal((int)length);
            HidJoystick joystick = null;
            try
            {
                if (GetRawInputDeviceInfo(handle, DevicePreparsed, descriptor, ref length) == uint.MaxValue) return null;
                HidCaps caps;
                if (HidP_GetCaps(descriptor, out caps) != HidSuccess || caps.UsagePage != GenericDesktop ||
                    Array.IndexOf(CollectionUsages, caps.Usage) < 0 || caps.InputReportByteLength == 0 ||
                    caps.NumberInputValueCaps == 0 || caps.NumberInputValueCaps > 256 ||
                    caps.NumberInputDataIndices == 0 || caps.NumberInputDataIndices > 4096) return null;
                string product = GetProductName(path);
                if (!string.IsNullOrEmpty(product) && product.IndexOf("Xbox", StringComparison.OrdinalIgnoreCase) >= 0) return null;

                ushort count = caps.NumberInputValueCaps;
                var capabilities = new HidValueCapability[count];
                if (HidP_GetValueCaps(0, capabilities, ref count, descriptor) != HidSuccess || count > capabilities.Length) return null;
                var axes = new AxisDescription[caps.NumberInputDataIndices];
                var groups = new List<AxisGroup>();
                var samples = new List<JoystickAxis>();
                for (int capability = 0; capability < count; capability++)
                    AddAxes(capabilities[capability], axes, groups, samples);
                if (samples.Count == 0) return null;
                joystick = new HidJoystick(descriptor, path, DisplayName(path, product), caps, axes, groups, samples);
                return joystick;
            }
            finally
            {
                if (joystick == null) Marshal.FreeHGlobal(descriptor);
            }
        }

        private static void AddAxes(HidValueCapability cap, AxisDescription[] axes, List<AxisGroup> groups,
            List<JoystickAxis> samples)
        {
            if (cap.IsAlias != 0 || cap.IsAbsolute == 0 || cap.BitSize == 0 || cap.BitSize > 32 ||
                cap.LogicalMaximum <= cap.LogicalMinimum) return;
            if (cap.IsRange == 0 && cap.ReportCount > 1)
            {
                // HidP_GetData skips repeated values with one shared usage, such as duplicate sliders.
                string groupName = AxisName(cap.UsagePage, cap.UsageMinimum);
                if (groupName != null && cap.ReportCount <= 32) groups.Add(new AxisGroup(cap, groupName, samples));
                return;
            }
            int usage = cap.UsageMinimum;
            int usageEnd = cap.IsRange != 0 ? cap.UsageMaximum : usage;
            int slot = cap.DataIndexMinimum;
            int slotEnd = Math.Min(axes.Length - 1, cap.IsRange != 0 ? cap.DataIndexMaximum : slot);
            for (; usage <= usageEnd && slot <= slotEnd; usage++, slot++)
            {
                string name = AxisName(cap.UsagePage, usage);
                if (name == null || axes[slot] != null) continue;
                string id = AxisId(cap.UsagePage, usage, slot);
                var sample = new JoystickAxis(id, name);
                axes[slot] = new AxisDescription(sample, cap);
                samples.Add(sample);
            }
        }

        public void ReadReport(IntPtr report)
        {
            uint count = (uint)data.Length;
            if (HidP_GetData(0, data, ref count, preparsed, report, (uint)InputReportLength) == HidSuccess && count <= data.Length)
            {
                for (int i = 0; i < count; i++)
                {
                    int slot = data[i].Index;
                    if (slot >= index.Length || index[slot] == null) continue;
                    AxisDescription axis = index[slot];
                    axis.Axis.SetValue(NormalizeAxis(data[i].Value, axis.Minimum, axis.Maximum, axis.Bits));
                }
            }
            foreach (AxisGroup group in groups) group.ReadReport(preparsed, report, (uint)InputReportLength);
        }

        public void Dispose()
        {
            Marshal.FreeHGlobal(preparsed);
        }
    }

    private static string AxisId(ushort page, int usage, int index)
    {
        return string.Format("{0:X4}:{1:X4}:{2:X4}", page, usage, index);
    }

    private sealed class AxisGroup
    {
        private readonly HidValueCapability capability;
        private readonly JoystickAxis[] axes;
        private readonly byte[] values;

        public AxisGroup(HidValueCapability cap, string name, List<JoystickAxis> samples)
        {
            capability = cap;
            axes = new JoystickAxis[cap.ReportCount];
            values = new byte[(cap.BitSize * cap.ReportCount + 7) / 8];
            string id = AxisId(cap.UsagePage, cap.UsageMinimum, cap.DataIndexMinimum);
            for (int i = 0; i < axes.Length; i++)
            {
                axes[i] = new JoystickAxis(id + ":" + (i + 1), name + " " + (i + 1));
                samples.Add(axes[i]);
            }
        }

        public void ReadReport(IntPtr preparsed, IntPtr report, uint length)
        {
            if (Marshal.ReadByte(report) != capability.ReportId) return;
            if (HidP_GetUsageValueArray(0, capability.UsagePage, capability.LinkCollection, capability.UsageMinimum,
                values, (ushort)values.Length, preparsed, report, length) != HidSuccess) return;
            for (int i = 0; i < axes.Length; i++)
            {
                uint value = PackedAxis(values, i * capability.BitSize, capability.BitSize);
                axes[i].SetValue(NormalizeAxis(value, capability.LogicalMinimum, capability.LogicalMaximum, capability.BitSize));
            }
        }
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct XInputState
    {
        public uint Packet;
        public ushort Buttons;
        public byte LeftTrigger, RightTrigger;
        private short leftX, leftY, rightX, rightY;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawDeviceRegistration
    {
        public ushort Page, Usage;
        public uint Flags;
        public IntPtr Target;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawHeader
    {
        public uint Type, Size;
        public IntPtr Device, WParam;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawDevice
    {
        public IntPtr Handle;
        public uint Type;
    }

    [StructLayout(LayoutKind.Explicit, Size = 64)]
    private struct HidCaps
    {
        [FieldOffset(0)] public ushort Usage;
        [FieldOffset(2)] public ushort UsagePage;
        [FieldOffset(4)] public ushort InputReportByteLength;
        [FieldOffset(48)] public ushort NumberInputValueCaps;
        [FieldOffset(50)] public ushort NumberInputDataIndices;
    }

    [StructLayout(LayoutKind.Explicit, Size = 72)]
    private struct HidValueCapability
    {
        [FieldOffset(0)] public ushort UsagePage;
        [FieldOffset(2)] public byte ReportId;
        [FieldOffset(3)] public byte IsAlias;
        [FieldOffset(6)] public ushort LinkCollection;
        [FieldOffset(12)] public byte IsRange;
        [FieldOffset(15)] public byte IsAbsolute;
        [FieldOffset(18)] public ushort BitSize;
        [FieldOffset(20)] public ushort ReportCount;
        [FieldOffset(40)] public int LogicalMinimum;
        [FieldOffset(44)] public int LogicalMaximum;
        // The unqualified Usage and DataIndex fields overlap the range minima.
        [FieldOffset(56)] public ushort UsageMinimum;
        [FieldOffset(58)] public ushort UsageMaximum;
        [FieldOffset(68)] public ushort DataIndexMinimum;
        [FieldOffset(70)] public ushort DataIndexMaximum;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct HidData
    {
        public ushort Index, Reserved;
        public uint Value;
    }

    [DllImport("xinput1_4.dll")]
    private static extern uint XInputGetState(uint userIndex, out XInputState state);
    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool RegisterRawInputDevices([In] RawDeviceRegistration[] devices, uint count, uint size);
    [DllImport("user32.dll")]
    private static extern uint GetRawInputDeviceList([Out] RawDevice[] devices, ref uint count, uint size);
    [DllImport("user32.dll")]
    private static extern uint GetRawInputData(IntPtr rawInput, uint command, IntPtr data, ref uint size, uint headerSize);
    [DllImport("user32.dll", EntryPoint = "GetRawInputDeviceInfoW", ExactSpelling = true)]
    private static extern uint GetRawInputDeviceInfo(IntPtr device, uint command, IntPtr data, ref uint size);
    [DllImport("user32.dll", EntryPoint = "GetRawInputDeviceInfoW", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern uint GetRawInputDeviceName(IntPtr device, uint command, StringBuilder name, ref uint size);
    [DllImport("kernel32.dll", EntryPoint = "CreateFileW", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern SafeFileHandle CreateFile(string path, uint access, uint share, IntPtr security, uint disposition, uint flags, IntPtr template);
    [DllImport("hid.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    [return: MarshalAs(UnmanagedType.U1)]
    private static extern bool HidD_GetProductString(SafeFileHandle device, StringBuilder product, uint size);
    [DllImport("hid.dll")]
    private static extern int HidP_GetCaps(IntPtr preparsed, out HidCaps caps);
    [DllImport("hid.dll")]
    private static extern int HidP_GetValueCaps(int type, [Out] HidValueCapability[] caps, ref ushort length, IntPtr preparsed);
    [DllImport("hid.dll")]
    private static extern int HidP_GetData(int type, [Out] HidData[] data, ref uint length, IntPtr preparsed, IntPtr report, uint reportLength);
    [DllImport("hid.dll")]
    private static extern int HidP_GetUsageValueArray(int type, ushort page, ushort linkCollection, ushort usage,
        [In, Out] byte[] values, ushort valuesLength, IntPtr preparsed, IntPtr report, uint reportLength);
}
