// SPDX-License-Identifier: MIT
using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;

public sealed partial class FlappyDroneNativeTx15
{
    private const int VideoFps = 30;
    private const int DemonstrationScore = 50;
    private const int MinimumReviewScore = 30;
    private const int FocusedAttempts = 3;
    private const int FocusedDeadlineMs = 160000;
    private const int DroneLeft = 98;
    private const int PipeWidth = 54;
    private const int PlayfieldTop = 48, PlayfieldBottom = 280;
    private const int PipeOutline = 0x7A09; // 0x78434B in the RGB565 framebuffer.
    private const int StickEnd = 1008;
    private const double ObservationInterval = 0.05;
    private const double ReactionDelay = 0.230;
    private const double TurnLead = 0.070;
    private const double StickRate = 1.4 * 2 * StickEnd;

    private Stopwatch videoClock;
    private FileStream videoFrames;
    private StreamWriter videoEvents;
    private int framesWritten, videoScore, videoBestScore, videoRuns, visualScore;
    private bool videoPlaying;

    private void RecordPlaythrough(IntPtr sim, string sdPath, string outputPath, Stopwatch sessionClock)
    {
        OpenGame(sim);
        VerifyMenu(sim, sdPath, false);
        Require(IsReadyScreen(), "The packaged title screen did not open.");

        using (videoFrames = File.Create(Path.Combine(outputPath, "lcd.rgb565")))
        using (videoEvents = new StreamWriter(Path.Combine(outputPath, "events.csv")))
        {
            videoEvents.WriteLine("time,event,score,run");
            double videoStart = sessionClock.Elapsed.TotalSeconds;
            videoClock = Stopwatch.StartNew();
            try
            {
                Pump(sim, 1300);
                SetAnalog(sim, LeftVertical, 235);
                Pump(sim, 450);
                SetAnalog(sim, LeftVertical, 0);
                Pump(sim, 550);

                FlipSf(sim);
                WaitForCrash(sim, 6500);
                Require(videoRuns == 1 && videoScore == 1, "Holding mid-stick should miss gate two.");
                for (int attempt = 1; attempt <= FocusedAttempts && videoBestScore < DemonstrationScore &&
                    videoClock.ElapsedMilliseconds < FocusedDeadlineMs; attempt++)
                {
                    SetAnalog(sim, LeftVertical, 0);
                    Pump(sim, 1600);
                    FlipSf(sim);
                    FlyFocusedRun(sim);
                    // Hold the gimbal after the target or time limit and capture the game's result.
                    if (videoPlaying) WaitForCrash(sim, 10000);
                    Console.WriteLine($"Focused attempt {attempt}: {videoScore} gaps.");
                }
                Require(videoRuns >= 2 && videoBestScore >= MinimumReviewScore,
                    $"The focused replay needs a run of {MinimumReviewScore} gaps for review (best {videoBestScore}, last {videoScore}).");
                Pump(sim, 2650);
                Console.WriteLine($"Recorded {framesWritten} native LCD frames at {VideoFps} fps. Focused target {DemonstrationScore}; best score {videoBestScore}, last run score {videoScore}.");
                File.WriteAllText(Path.Combine(outputPath, "timing.txt"), FormattableString.Invariant(
                    $"{videoStart:F6}\n{sessionClock.Elapsed.TotalSeconds:F6}\n{framesWritten}"));
            }
            finally { videoClock = null; }
        }
    }

    private void WaitForCrash(IntPtr sim, int milliseconds)
    {
        var timeout = Stopwatch.StartNew();
        while (videoPlaying && timeout.ElapsedMilliseconds < milliseconds) Pump(sim, 20);
        Require(!videoPlaying, "The demonstration did not reach the result screen.");
    }

    private void CapturePlaythroughFrame()
    {
        if (videoClock == null) return;
        double elapsed = videoClock.Elapsed.TotalSeconds;
        bool result = HasColor(190, 85, 0xFF8167);
        if (videoPlaying && result)
        {
            VideoEvent(elapsed, "crash");
            videoPlaying = false;
        }
        else if (!IsReadyScreen() && !result)
        {
            int scoreSample = Fingerprint(214, 16, 51, 28);
            if (!videoPlaying)
            {
                videoPlaying = true;
                videoScore = 0;
                videoRuns++;
                visualScore = scoreSample;
                VideoEvent(elapsed, "start");
            }
            else if (scoreSample != visualScore)
            {
                visualScore = scoreSample;
                videoScore++;
                videoBestScore = Math.Max(videoBestScore, videoScore);
                VideoEvent(elapsed, "point");
            }
        }

        // Preserve wall time when Companion presents fewer than 30 distinct frames per second.
        while (framesWritten <= elapsed * VideoFps)
        {
            videoFrames.Write(frame);
            framesWritten++;
        }
    }

    private void VideoEvent(double time, string label)
    {
        videoEvents.WriteLine(string.Format(CultureInfo.InvariantCulture,
            "{0:F3},{1},{2},{3}", time, label, videoScore, videoRuns));
    }

    private void FlyFocusedRun(IntPtr sim)
    {
        var variation = new Random(2026);
        Span<VisibleGap> previous = stackalloc VisibleGap[4];
        Span<VisibleGap> visible = stackalloc VisibleGap[4];
        int previousCount = 0, previousFrame = -1, plannedGate = 0;
        double now = videoClock.Elapsed.TotalSeconds;
        double nextLook = now, lastLook = now, lastInput = now, speed = 162;
        double hand = 0, targetStick = 0, pendingStick = 0, moveAt = double.PositiveInfinity;

        while (videoPlaying && videoScore < DemonstrationScore && videoClock.ElapsedMilliseconds < FocusedDeadlineMs)
        {
            now = videoClock.Elapsed.TotalSeconds;
            if (now >= nextLook && updates != previousFrame)
            {
                // Stay on the original observation clock even when a frame arrives late.
                nextLook += (Math.Floor((now - nextLook) / ObservationInterval) + 1) * ObservationInterval;
                previousFrame = updates;
                int count = ReadVisibleGaps(visible);
                speed = EstimateSpeed(previous[..previousCount], visible[..count], now - lastLook, speed);

                int gate = videoScore + 1;
                double predictedTrailingEdge = DroneLeft + speed * (ReactionDelay + TurnLead);
                for (int i = 0; i < count; i++)
                {
                    var gap = visible[i];
                    if (gap.RightEdge <= DroneLeft) continue;
                    if (gap.RightEdge <= predictedTrailingEdge && i + 1 < count)
                    {
                        gate++;
                        continue;
                    }

                    if (gate > plannedGate)
                    {
                        // Use a visible gap center with a small, stable aiming error, then move the stick.
                        double height = gap.CenterY + 12 * variation.NextDouble() - 6;
                        double fraction = Math.Clamp(Math.Round((280 - height) * 48 / 232) / 48, 0, 1);
                        pendingStick = StickEnd * (2 * fraction - 1);
                        moveAt = now + ReactionDelay + 0.060 * variation.NextDouble() - 0.030;
                        plannedGate = gate;
                    }
                    break;
                }

                visible[..count].CopyTo(previous);
                previousCount = count;
                lastLook = now;
            }

            if (now >= moveAt)
            {
                targetStick = pendingStick;
                moveAt = double.PositiveInfinity;
            }
            double travel = StickRate * Math.Min(now - lastInput, ObservationInterval);
            hand += Math.Clamp(targetStick - hand, -travel, travel);
            lastInput = now;
            SetAnalog(sim, LeftVertical, (short)Math.Round(hand));
            Pump(sim, 10);
        }
    }

    private readonly record struct VisibleGap(int RightEdge, int Top, int Bottom)
    {
        public double CenterY => (Top + Bottom) / 2.0;
    }

    private int ReadVisibleGaps(Span<VisibleGap> visible, bool includeCropped = false)
    {
        // Probe the two visible outer rails and the gap-facing caps. The pipe
        // interiors can have any texture without being mistaken for an opening.
        const int minimumVisibleWidth = 6;
        int first = includeCropped ? minimumVisibleWidth - PipeWidth : 0;
        int last = Width - (includeCropped ? minimumVisibleWidth : PipeWidth);
        int count = 0;
        for (int left = first; left <= last && count < visible.Length; left++)
        {
            int right = left + PipeWidth - 1;
            int railX = left >= 0 ? left : right;
            int otherX = right < Width ? right : railX;
            if (!HasPipeRails(railX, otherX, PlayfieldTop) ||
                !HasPipeRails(railX, otherX, PlayfieldBottom - 1)) continue;

            int top = PlayfieldTop + 1, bottom = PlayfieldBottom - 1;
            while (top < PlayfieldBottom && HasPipeRails(railX, otherX, top)) top++;
            while (bottom > top && HasPipeRails(railX, otherX, bottom - 1)) bottom--;
            if (bottom - top < 45 || bottom - top > 90) continue;

            int start = Math.Max(left, 0), end = Math.Min(right, Width - 1);
            if (!HasPipeCap(start, end, top - 1) || !HasPipeCap(start, end, bottom)) continue;
            visible[count++] = new VisibleGap(right + 1, top, bottom);
        }
        return count;
    }

    private bool HasPipeRails(int left, int right, int y) =>
        Pixel(left, y) == PipeOutline && Pixel(right, y) == PipeOutline;

    private bool HasPipeCap(int left, int right, int y) =>
        Pixel(left, y) == PipeOutline && Pixel((left + right) / 2, y) == PipeOutline &&
        Pixel(right, y) == PipeOutline;

    private static double EstimateSpeed(ReadOnlySpan<VisibleGap> previous, ReadOnlySpan<VisibleGap> visible,
        double elapsed, double speed)
    {
        if (elapsed <= 0) return speed;
        double sum = 0;
        int matches = 0;
        foreach (var gap in visible)
        {
            foreach (var old in previous)
            {
                double observed = (old.RightEdge - gap.RightEdge) / elapsed;
                // Allow for frame timing and pixel rounding near full speed. Adjacent pipes still move much farther than this.
                if (observed < 110 || observed > 420) continue;
                sum += observed;
                matches++;
                break;
            }
        }
        return matches == 0 ? speed : (speed + sum / matches) / 2;
    }
}
