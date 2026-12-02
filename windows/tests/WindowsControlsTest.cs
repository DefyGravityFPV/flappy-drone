using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

internal static class WindowsControlsTest
{
    private const BindingFlags Internals = BindingFlags.Instance | BindingFlags.NonPublic;

    [STAThread]
    private static void Main(string[] args)
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        ControllerInputTests.Run();
        ControlProfile radio = ExerciseSetup(args[1]);
        string state = Path.Combine(args[1], "state");
        ControlPreferences.Save(state, radio);
        radio = ControlPreferences.Load(state);
        Check(radio.Mode == InputMode.Radio && radio.Axis == "z" && radio.Low == 0.93 && radio.High == 0.06,
            "Saved RC calibration changed on reopen.");
        ExerciseFlight(args[0], state, radio);
        Console.WriteLine("Windows controls passed: XInput edges and trigger holds, keyboard press/release, live-axis UI and ambiguity, reversed RC throttle, settings reload, controller-loss pause/resume, and native Lua flight.");
    }

    private static void Check(bool condition, string message)
    {
        if (!condition) throw new InvalidOperationException(message);
    }

    private static T Read<T>(object owner, string name)
    {
        return (T)owner.GetType().GetField(name, Internals).GetValue(owner);
    }

    private static void Set(object owner, string name, object value)
    {
        owner.GetType().GetField(name, Internals).SetValue(owner, value);
    }

    private static void Invoke(object owner, string name, params object[] args)
    {
        owner.GetType().GetMethod(name, Internals).Invoke(owner, args);
    }

    private static void PutRadio(ControllerInput input, JoystickSample radio)
    {
        var fixtures = Read<List<JoystickSample>>(input, "joysticks");
        fixtures.Clear();
        fixtures.Add(radio);
    }

    private static void Capture(Form window, string path)
    {
        using (var bitmap = new Bitmap(window.Width, window.Height))
        {
            window.DrawToBitmap(bitmap, new Rectangle(Point.Empty, bitmap.Size));
            bitmap.Save(path, ImageFormat.Png);
        }
    }

    private static JoystickAxis Axis(string id, string name, double value)
    {
        var axis = new JoystickAxis(id, name);
        axis.SetValue(value);
        return axis;
    }

    private static ControlProfile ExerciseSetup(string output)
    {
        using (var input = new ControllerInput())
        using (var dialog = new ControlsSetup(input, new ControlProfile()))
        {
            dialog.ShowInTaskbar = false;
            dialog.Opacity = 0;
            dialog.Show();
            Read<Timer>(dialog, "timer").Stop();
            var z = Axis("z", "Z axis", 0.93);
            var y = Axis("y", "Y axis", 0.51);
            var axes = new[] {Axis("x", "X axis", 0.45), y, z, Axis("rx", "X rotation", 0.53),
                Axis("ry", "Y rotation", 0.32), Axis("rz", "Z rotation", 0.50),
                Axis("s", "Slider", 0.57), Axis("d", "Dial", 0.39)};
            var radio = new JoystickSample("test-radio", "USB RC Radio · 8 axes", axes);
            PutRadio(input, radio);
            Invoke(dialog, "UpdateLive");
            var devices = Read<ComboBox>(dialog, "devices");
            Check(devices.Items.Count == 4, "Connected USB radio did not appear in setup.");
            devices.SelectedIndex = 3;
            var capture = Read<Button>(dialog, "capture");
            var apply = Read<Button>(dialog, "apply");
            Check(capture.Enabled && !apply.Enabled, "Uncalibrated USB radio can be selected.");
            capture.PerformClick();
            z.SetValue(0.06);
            y.SetValue(0.50);
            Invoke(dialog, "UpdateLive");
            capture.PerformClick();
            Check(apply.Enabled && dialog.Controls.Count > 6, "Setup did not detect the reversed throttle.");

            z.SetValue(0.33);
            Invoke(dialog, "UpdateLive");
            Capture(dialog, Path.Combine(output, "FlappyDrone-Windows-Controls.png"));
            apply.PerformClick();
            Check(dialog.Profile != null && dialog.Profile.Axis == "z" && dialog.Profile.Mode == InputMode.Radio,
                "Setup chose the wrong radio axis.");
            var lowA = Axis("a", "A", 0.1);
            var lowB = Axis("b", "B", 0.9);
            var ambiguous = new AxisCalibration(new[] {lowA, lowB});
            lowA.SetValue(0.94);
            lowB.SetValue(0.08);
            Check(ambiguous.CaptureHigh(new[] {lowA, lowB}) == null && ambiguous.CanUse("b"),
                "Two axes moving together should allow a manual selection.");
            return dialog.Profile;
        }
    }

    private static void ExerciseFlight(string player, string state, ControlProfile radio)
    {
        using (var window = new GameWindow(player, state))
        {
            window.ShowInTaskbar = false;
            window.Opacity = 0;
            window.Show();
            Read<Timer>(window, "timer").Stop();
            var input = Read<ControllerInput>(window, "input");
            var z = Axis("z", "Z axis", 0.93);
            PutRadio(input, new JoystickSample(radio.Device, "Test radio", new[] {z}));
            Invoke(window, "Accept");
            Check(Read<double>(window, "target") == 0, "RC minimum did not start at minimum.");
            z.SetValue(0.06);
            Invoke(window, "StepFlight");
            Check(Read<double>(window, "target") == 1, "Reversed RC maximum did not become maximum.");
            z.SetValue(0.495);
            Invoke(window, "StepFlight");
            Check(Math.Abs(Read<double>(window, "target") - 0.5) < 0.00001, "Midpoint from RC axis was distorted.");

            Read<List<JoystickSample>>(input, "joysticks").Clear();
            Set(window, "foreground", true);
            Invoke(window, "Tick", null, EventArgs.Empty);
            Check(Read<bool>(window, "disconnected") && Read<object>(window, "screen").ToString() == "Paused",
                "Flight did not pause when the USB controller disappeared.");
            PutRadio(input, new JoystickSample(radio.Device, "Test radio", new[] {z}));
            Invoke(window, "Tick", null, EventArgs.Empty);
            Check(Read<object>(window, "screen").ToString() == "Paused", "Reconnecting USB advanced flight without the user.");
            Invoke(window, "Accept");
            Check(Read<object>(window, "screen").ToString() == "Playing", "Could not resume after USB reconnection.");

            Invoke(window, "Back");
            Invoke(window, "Back");
            Set(window, "profile", new ControlProfile {Mode = InputMode.Xbox});
            Set(window, "xbox", input.ReadXbox(0, 0, 255, 0));
            Invoke(window, "Accept");
            for (int i = 0; i < 10; i++) Invoke(window, "StepFlight");
            Check(Math.Abs(Read<double>(window, "target") - 0.7) < 0.00001, "RT did not raise target height.");
            double release = Read<double>(window, "target");
            Set(window, "xbox", input.ReadXbox(0, 0, 0, 0));
            Invoke(window, "StepFlight");
            Set(window, "xbox", input.ReadXbox(0, 91, 91, 0));
            Invoke(window, "StepFlight");
            Check(release == Read<double>(window, "target"), "Released or equal trigger pulls changed target height.");
            Set(window, "xbox", input.ReadXbox(0, 150, 0, 0));
            Invoke(window, "StepFlight");
            double partialPull = release - Read<double>(window, "target");
            Check(partialPull > 0 && partialPull < 0.02, "LT did not lower the target proportionally.");

            Invoke(window, "Back");
            Invoke(window, "Back");
            Set(window, "profile", new ControlProfile {Mode = InputMode.Keyboard});
            Invoke(window, "OnKeyDown", new KeyEventArgs(Keys.Enter));
            Invoke(window, "OnKeyUp", new KeyEventArgs(Keys.Enter));
            Invoke(window, "OnKeyDown", new KeyEventArgs(Keys.Up));
            Invoke(window, "StepFlight");
            Invoke(window, "OnKeyUp", new KeyEventArgs(Keys.Up));
            var target = Read<double>(window, "target");
            Invoke(window, "StepFlight");
            Check(target > 0.5 && target == Read<double>(window, "target"), "Keyboard release did not hold the target.");
            var game = Read<FlightSession>(window, "game");
            game.Reset(1);
            Set(window, "target", 0.5);
            for (int i = 0; i < 150 && game.Score == 0; i++) Invoke(window, "StepFlight");
            Check(game.Score == 1 && !game.Finished, "The Windows player did not clear and score the opening gap.");
        }
    }
}
