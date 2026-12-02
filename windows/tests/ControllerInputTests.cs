using System;
using System.Runtime.InteropServices;

internal static class ControllerInputTests
{
    private static void Check(bool condition, string message)
    {
        if (!condition) throw new InvalidOperationException(message);
    }

    internal static void Run()
    {
        using (var controllers = new ControllerInput())
        {
            const ushort a = 0x1000, b = 0x2000, down = 0x0002;
            XboxSample initial = controllers.ReadXbox(0, 255, 8, a);
            Check(initial.Connected && initial.LeftTrigger == 1 && initial.RightTrigger == 0 && !initial.Accept,
                "A newly connected Xbox pad must report both triggers without activating a held button.");
            controllers.ReadXbox(0, 0, 0, 0);
            XboxSample pressed = controllers.ReadXbox(0, 80, 80, a | b | down);
            Check(pressed.LeftTrigger > 0 && pressed.LeftTrigger < 1 && pressed.LeftTrigger == pressed.RightTrigger &&
                pressed.Accept && pressed.Back && pressed.Down && !pressed.Up,
                "An Xbox sample needs analog, independent trigger pulls and directional/button edges.");
            XboxSample held = controllers.ReadXbox(0, 80, 80, a | b | down);
            Check(!held.Accept && !held.Back && !held.Down, "A held Xbox button generated a duplicate edge.");
            XboxSample unplugged = controllers.ReadXbox(-1, 0, 0, 0);
            Check(!unplugged.Connected && unplugged.LeftTrigger == 0 && unplugged.RightTrigger == 0,
                "A disconnected Xbox pad retained stale input.");
            Check(!controllers.ReadXbox(0, 0, 0, b).Back, "A reconnect activated a held button.");
            controllers.ReadXbox(0, 0, 0, 0);
            Check(controllers.ReadXbox(0, 0, 0, b).Back, "A released Xbox button did not re-arm.");
        }

        Check(ControllerInput.NormalizeAxis(0, 0, 2047, 16) == 0 &&
            ControllerInput.NormalizeAxis(2047, 0, 2047, 16) == 1 &&
            Math.Abs(ControllerInput.NormalizeAxis(1024, 0, 2047, 16) - 0.5) < 0.001,
            "An EdgeTX Classic 11-bit axis did not cover the game range.");
        Check(ControllerInput.NormalizeAxis(0x8000, -32768, 32767, 16) == 0 &&
            ControllerInput.NormalizeAxis(0x7fff, -32768, 32767, 16) == 1 &&
            Math.Abs(ControllerInput.NormalizeAxis(0, -32768, 32767, 16) - 0.5) < 0.001,
            "A signed RC HID axis did not cover the game range.");

        string[] classicNames = { "X", "Y", "Z", "X rotation", "Y rotation", "Z rotation", "Slider", "Dial" };
        for (int i = 0; i < classicNames.Length; i++)
            Check(ControllerInput.AxisName(1, 0x30 + i) == classicNames[i], "An EdgeTX Classic axis is missing.");
        Check(ControllerInput.AxisName(2, 0xbb) == "Throttle" && ControllerInput.AxisName(1, 0x39) == null,
            "A simulation throttle or hat switch was not classified correctly.");
        byte[] groupedSliders = BitConverter.GetBytes(1250u | (1780u << 11));
        Check(ControllerInput.PackedAxis(groupedSliders, 0, 11) == 1250 &&
            ControllerInput.PackedAxis(groupedSliders, 11, 11) == 1780,
            "Repeated HID axis usages did not decode independently across byte boundaries.");

        var throttle = new JoystickAxis("0001:0032:0002", "Z");
        var radio = new JoystickSample("fixture", "USB RC radio", new[] { throttle });
        Check(!radio.Axes[0].HasValue, "A newly connected axis appeared calibrated before its first report.");
        throttle.SetValue(0.27);
        Check(radio.Axes[0].HasValue && radio.Axes[0].Value == 0.27, "An RC report did not update the live sample.");

        CheckNativeSize("XInputState", 16);
        CheckNativeSize("RawHeader", IntPtr.Size == 8 ? 24 : 16);
        CheckNativeSize("RawDevice", IntPtr.Size == 8 ? 16 : 8);
        CheckNativeSize("RawDeviceRegistration", IntPtr.Size == 8 ? 16 : 12);
        CheckNativeSize("HidCaps", 64);
        CheckNativeSize("HidValueCapability", 72);
        CheckNativeSize("HidData", 8);
    }

    private static void CheckNativeSize(string name, int expected)
    {
        Type layout = typeof(ControllerInput).GetNestedType(name, System.Reflection.BindingFlags.NonPublic);
        Check(Marshal.SizeOf(layout) == expected, name + " did not match its Windows native structure size.");
    }
}
