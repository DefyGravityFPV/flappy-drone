using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;

internal enum InputMode { Auto, Keyboard, Xbox, Radio }

internal sealed class ControlProfile
{
    public InputMode Mode;
    public string Device;
    public string Axis;
    public double Low;
    public double High = 1;

    public static double Clamp(double value)
    {
        return Math.Max(0, Math.Min(1, value));
    }

    public static double MoveTarget(double target, double down, double up, double seconds)
    {
        return Clamp(target + (up - down) * 1.2 * seconds);
    }

    public double Height(double axis)
    {
        return Clamp((axis - Low) / (High - Low));
    }
}

internal sealed class AxisCalibration
{
    private const double MinimumTravel = 0.18;
    private readonly Dictionary<string, double> low;
    private Dictionary<string, double> high;

    public AxisCalibration(IEnumerable<JoystickAxis> axes)
    {
        low = Read(axes);
    }

    private static Dictionary<string, double> Read(IEnumerable<JoystickAxis> axes)
    {
        return axes.Where(axis => axis.HasValue).ToDictionary(axis => axis.Id, axis => axis.Value);
    }

    public string CaptureHigh(IEnumerable<JoystickAxis> axes)
    {
        high = Read(axes);
        var candidates = low.Keys.Where(CanUse).OrderByDescending(Travel).Take(2).ToArray();
        if (candidates.Length == 0 || (candidates.Length == 2 && Travel(candidates[0]) - Travel(candidates[1]) < 0.10))
            return null;
        return candidates[0];
    }

    private double Travel(string axis)
    {
        return Math.Abs(high[axis] - low[axis]);
    }

    public bool CanUse(string axis)
    {
        return axis != null && high != null && low.ContainsKey(axis) && high.ContainsKey(axis) && Travel(axis) >= MinimumTravel;
    }

    public ControlProfile Profile(string device, string axis)
    {
        return new ControlProfile { Mode = InputMode.Radio, Device = device, Axis = axis, Low = low[axis], High = high[axis] };
    }
}

internal sealed class ControlsSetup : Form
{
    internal static readonly Color Ink = Color.FromArgb(17, 22, 35);
    internal static readonly Color Panel = Color.FromArgb(29, 36, 53);
    internal static readonly Color TextColor = Color.FromArgb(244, 241, 231);
    internal static readonly Color Muted = Color.FromArgb(174, 185, 202);
    internal static readonly Color Teal = Color.FromArgb(126, 232, 209);
    internal static readonly Color Copper = Color.FromArgb(255, 187, 128);
    private readonly ControllerInput input;
    private readonly ControlProfile original;
    private readonly Timer timer = new Timer { Interval = 50 };
    private readonly ComboBox devices = new ComboBox();
    private readonly ListBox meter = new ListBox();
    private readonly Label instructions;
    private readonly Label result;
    private readonly Label meterTitle;
    private readonly Button capture;
    private readonly Button apply;
    private readonly Font axisFont = new Font("Segoe UI", 10);
    private XboxSample xbox;
    private readonly List<MeterRow> rows = new List<MeterRow>();
    private AxisCalibration calibration;
    private bool highCaptured;
    private bool refresh;
    private bool captureRequested;

    private sealed class DeviceChoice
    {
        public InputMode Mode;
        public string Id;
        public string Name;
        public override string ToString() { return Name; }
    }

    private sealed class MeterRow
    {
        public string Id;
        public string Name;
        public double? Value;
        public override string ToString() { return Name; }
    }

    public ControlsSetup(ControllerInput input, ControlProfile profile)
    {
        this.input = input;
        original = profile;
        Text = "Flappy Drone — Controls";
        StartPosition = FormStartPosition.CenterParent;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        MinimizeBox = false;
        ShowInTaskbar = false;
        ClientSize = new Size(746, 600);
        AutoScaleMode = AutoScaleMode.Dpi;
        BackColor = Ink;
        ForeColor = TextColor;
        Font = new Font("Segoe UI", 10);

        var accent = new Panel { BackColor = Teal, Location = new Point(26, 25), Size = new Size(4, 48) };
        Controls.Add(accent);
        AddLabel("Flight controls", 44, 15, 650, 42, 25, FontStyle.Bold, TextColor);
        AddLabel("Set the drone’s height with a keyboard, Xbox controller, or USB radio.", 46, 57, 640, 25, 10, FontStyle.Regular, Muted);
        AddLabel("INPUT DEVICE", 27, 98, 300, 24, 9, FontStyle.Bold, Teal);

        devices.SetBounds(28, 125, 690, 32);
        devices.DropDownStyle = ComboBoxStyle.DropDownList;
        devices.FlatStyle = FlatStyle.Flat;
        devices.DrawMode = DrawMode.OwnerDrawFixed;
        devices.ItemHeight = 23;
        devices.BackColor = Panel;
        devices.ForeColor = TextColor;
        devices.AccessibleName = "Input device";
        devices.SelectedIndexChanged += DeviceChanged;
        devices.DrawItem += DrawDevice;
        Controls.Add(devices);

        instructions = AddLabel("", 28, 169, 690, 56, 10, FontStyle.Regular, TextColor);
        meterTitle = AddLabel("LIVE INPUT", 28, 224, 690, 22, 9, FontStyle.Bold, Teal);
        meter.SetBounds(28, 252, 690, 244);
        meter.IntegralHeight = false;
        meter.DrawMode = DrawMode.OwnerDrawFixed;
        meter.ItemHeight = 30;
        meter.BorderStyle = BorderStyle.None;
        meter.BackColor = Panel;
        meter.ForeColor = TextColor;
        meter.AccessibleName = "Live axes. Select a throttle axis if identification is ambiguous.";
        meter.DrawItem += DrawMeter;
        meter.SelectedIndexChanged += delegate { if (!refresh) UpdateStatus(); };
        Controls.Add(meter);

        result = AddLabel("", 28, 500, 690, 26, 10, FontStyle.Bold, Copper);
        capture = MakeButton("Capture low", 28, 540, 160, false);
        capture.Click += CaptureEndpoint;
        var cancel = MakeButton("Cancel", 474, 540, 112, false);
        cancel.DialogResult = DialogResult.Cancel;
        CancelButton = cancel;
        apply = MakeButton("Use controls", 597, 540, 122, true);
        apply.Click += Apply;
        AcceptButton = apply;
        timer.Tick += delegate { UpdateLive(); };
    }

    public ControlProfile Profile { get; private set; }

    private Label AddLabel(string text, int x, int y, int width, int height, int points, FontStyle style, Color color)
    {
        var label = new Label { Text = text, ForeColor = color, Font = new Font("Segoe UI", points, style) };
        label.SetBounds(x, y, width, height);
        Controls.Add(label);
        return label;
    }

    private Button MakeButton(string text, int x, int y, int width, bool primary)
    {
        var button = new Button { Text = text, FlatStyle = FlatStyle.Flat,
            BackColor = primary ? Teal : Panel, ForeColor = primary ? Ink : TextColor };
        button.FlatAppearance.BorderColor = primary ? Teal : Color.FromArgb(69, 85, 104);
        button.FlatAppearance.MouseOverBackColor = primary ? Color.FromArgb(177, 249, 231) : Color.FromArgb(47, 61, 81);
        button.SetBounds(x, y, width, 37);
        Controls.Add(button);
        return button;
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        input.Attach(Handle);
        UpdateLive();
        timer.Start();
    }

    protected override void WndProc(ref Message message)
    {
        if (input != null) input.ProcessMessage(message.Msg, message.WParam, message.LParam);
        base.WndProc(ref message);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) { timer.Dispose(); axisFont.Dispose(); }
        base.Dispose(disposing);
    }

    private DeviceChoice Choice { get { return devices.SelectedItem as DeviceChoice; } }

    private JoystickSample Radio
    {
        get { return Choice == null ? null : input.Joysticks.FirstOrDefault(device => device.Id == Choice.Id); }
    }

    private MeterRow SelectedAxis { get { return meter.SelectedItem as MeterRow; } }

    private void UpdateDevices()
    {
        var selected = Choice;
        var selectedMode = selected != null ? selected.Mode : original.Mode;
        var selectedId = selected != null ? selected.Id : original.Device;
        var items = new List<DeviceChoice> {
            new DeviceChoice { Mode = InputMode.Auto, Name = "Auto · Xbox or keyboard" },
            new DeviceChoice { Mode = InputMode.Keyboard, Name = "Keyboard" },
            new DeviceChoice { Mode = InputMode.Xbox, Name = "Xbox controller" }
        };
        items.AddRange(input.Joysticks.Select(device => new DeviceChoice { Mode = InputMode.Radio, Id = device.Id, Name = device.Name }));
        if (selectedMode == InputMode.Radio && !items.Any(item => item.Id == selectedId))
            items.Add(new DeviceChoice { Mode = InputMode.Radio, Id = selectedId, Name = "Saved USB radio · disconnected" });
        var old = devices.Items.Cast<DeviceChoice>();
        if (devices.DroppedDown || items.Select(item => item.Mode + item.Id + item.Name).SequenceEqual(old.Select(item => item.Mode + item.Id + item.Name)))
            return;
        refresh = true;
        devices.BeginUpdate();
        devices.Items.Clear();
        devices.Items.AddRange(items.ToArray());
        devices.SelectedIndex = Math.Max(0, items.FindIndex(item => item.Mode == selectedMode && (selectedMode != InputMode.Radio || item.Id == selectedId)));
        devices.EndUpdate();
        refresh = false;
    }

    private void DeviceChanged(object sender, EventArgs e)
    {
        if (refresh) return;
        calibration = null;
        highCaptured = captureRequested = false;
        UpdateRows();
        UpdateStatus();
    }

    private void UpdateLive()
    {
        xbox = input.Poll();
        if (xbox.Back) { DialogResult = DialogResult.Cancel; Close(); return; }
        UpdateDevices();
        UpdateRows();
        UpdateStatus();
    }

    private void UpdateRows()
    {
        var oldId = SelectedAxis == null ? null : SelectedAxis.Id;
        meter.SelectionMode = Choice != null && Choice.Mode == InputMode.Radio ? SelectionMode.One : SelectionMode.None;
        var radio = Radio;
        var next = new List<MeterRow>();
        if (radio != null)
            next.AddRange(radio.Axes.Select(axis => new MeterRow { Id = axis.Id, Name = axis.Name, Value = axis.HasValue ? (double?)axis.Value : null }));
        else if (Choice != null && (Choice.Mode == InputMode.Xbox || (Choice.Mode == InputMode.Auto && xbox.Connected)))
        {
            next.Add(new MeterRow { Id = "LT", Name = "LT · Lower", Value = xbox.Connected ? (double?)xbox.LeftTrigger : null });
            next.Add(new MeterRow { Id = "RT", Name = "RT · Raise", Value = xbox.Connected ? (double?)xbox.RightTrigger : null });
        }
        if (!next.Select(row => row.Id + row.Name).SequenceEqual(rows.Select(row => row.Id + row.Name)))
        {
            refresh = true;
            meter.BeginUpdate();
            meter.Items.Clear();
            meter.Items.AddRange(next.ToArray());
            string wanted = oldId ?? (Choice != null && Choice.Id == original.Device ? original.Axis : null);
            if (meter.SelectionMode != SelectionMode.None) meter.SelectedIndex = next.FindIndex(row => row.Id == wanted);
            meter.EndUpdate();
            refresh = false;
        }
        rows.Clear();
        rows.AddRange(next);
        meter.Invalidate();
    }

    private void UpdateStatus()
    {
        if (Choice == null) return;
        var radio = Radio;
        bool radioMode = Choice.Mode == InputMode.Radio;
        bool xboxMode = Choice.Mode == InputMode.Xbox || (Choice.Mode == InputMode.Auto && xbox.Connected);
        bool hasData = radio != null && radio.Axes.Any(sample => sample.HasValue);
        var axis = SelectedAxis;
        bool selected = axis != null && highCaptured && calibration.CanUse(axis.Id);
        bool saved = radio != null && radio.Id == original.Device && original.Axis != null && !captureRequested
            && radio.Axes.Any(sample => sample.Id == original.Axis && sample.HasValue);
        meter.Visible = meterTitle.Visible = radioMode || xboxMode;
        capture.Visible = radioMode;
        capture.Enabled = hasData;
        capture.Text = calibration != null && !highCaptured ? "Capture high" : "Capture low";
        apply.Enabled = !radioMode || selected || saved;

        if (radioMode)
        {
            instructions.Text = !hasData ? "Connect your radio in USB Joystick mode, then move the throttle. Keep both RF modules off."
                : selected ? "Move the throttle to check the highlighted axis, then choose Use controls."
                : highCaptured ? "Choose the throttle axis above, or capture the endpoints again."
                : calibration == null ? "Move the throttle fully down, then choose Capture low."
                : "Move just the throttle fully up, then choose Capture high.";
            result.Text = selected ? "Throttle identified · " + axis.Name
                : highCaptured ? "Choose a moving axis above or capture the two positions again."
                : saved ? "Saved throttle axis ready. Capture low to recalibrate."
                : hasData ? "Capture both endpoints to identify the throttle and its direction." : "Waiting for joystick input";
        }
        else if (xboxMode)
        {
            instructions.Text = "RT raises the target height and LT lowers it. Pull farther to move faster. Release both to hold the target.\nA starts, retries, or resumes. B pauses or goes back.";
            result.Text = xbox.Connected ? "Xbox controller connected" : "Waiting for an Xbox controller";
        }
        else
        {
            instructions.Text = "Use ↑ and ↓ to change target height. Enter plays or resumes. Esc pauses or goes back.";
            result.Text = "USB radio missing? Select USB Joystick on your radio.";
        }
    }

    private void CaptureEndpoint(object sender, EventArgs e)
    {
        var radio = Radio;
        if (radio == null) return;
        if (calibration == null || highCaptured)
        {
            calibration = new AxisCalibration(radio.Axes);
            highCaptured = false;
            captureRequested = true;
            meter.ClearSelected();
        }
        else
        {
            highCaptured = true;
            var id = calibration.CaptureHigh(radio.Axes);
            meter.SelectedIndex = id == null ? -1 : rows.FindIndex(row => row.Id == id);
        }
        UpdateStatus();
    }

    private void Apply(object sender, EventArgs e)
    {
        if (!apply.Enabled || Choice == null) return;
        Profile = Choice.Mode != InputMode.Radio ? new ControlProfile { Mode = Choice.Mode }
            : highCaptured && SelectedAxis != null && calibration.CanUse(SelectedAxis.Id)
                ? calibration.Profile(Choice.Id, SelectedAxis.Id) : original;
        DialogResult = DialogResult.OK;
        Close();
    }

    private void DrawMeter(object sender, DrawItemEventArgs args)
    {
        if (args.Index < 0 || args.Index >= rows.Count) return;
        var row = rows[args.Index];
        var area = args.Bounds;
        var g = args.Graphics;
        bool selected = (args.State & DrawItemState.Selected) != 0;
        using (var back = new SolidBrush(selected ? Color.FromArgb(45, 68, 80) : Panel)) g.FillRectangle(back, area);
        TextRenderer.DrawText(g, row.Name, axisFont, new Rectangle(area.X + 12, area.Y, 160, area.Height), TextColor,
            TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
        var track = new Rectangle(area.X + 178, area.Y + (area.Height - 8) / 2, area.Width - 255, 8);
        using (var trackBrush = new SolidBrush(Color.FromArgb(54, 65, 85))) g.FillRectangle(trackBrush, track);
        if (row.Value.HasValue)
        {
            int length = (int)Math.Round(track.Width * ControlProfile.Clamp(row.Value.Value));
            if (length > 0)
                using (var fill = new SolidBrush(selected ? Copper : Teal)) g.FillRectangle(fill, track.X, track.Y, length, track.Height);
        }
        string value = row.Value.HasValue ? row.Value.Value.ToString("P0") : "—";
        TextRenderer.DrawText(g, value, axisFont, new Rectangle(area.Right - 68, area.Y, 54, area.Height), Muted,
            TextFormatFlags.Right | TextFormatFlags.VerticalCenter);
        if (selected) args.DrawFocusRectangle();
    }

    private void DrawDevice(object sender, DrawItemEventArgs args)
    {
        bool highlighted = (args.State & DrawItemState.Selected) != 0 && (args.State & DrawItemState.ComboBoxEdit) == 0;
        using (var background = new SolidBrush(highlighted ? Color.FromArgb(45, 68, 80) : Panel))
            args.Graphics.FillRectangle(background, args.Bounds);
        if (args.Index < 0 || args.Index >= devices.Items.Count) return;
        var text = new Rectangle(args.Bounds.X + 6, args.Bounds.Y, args.Bounds.Width - 12, args.Bounds.Height);
        TextRenderer.DrawText(args.Graphics, devices.Items[args.Index].ToString(), axisFont, text, TextColor,
            TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
        args.DrawFocusRectangle();
    }
}
