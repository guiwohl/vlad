using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

public static class EchoMeter
{
    const byte Letter = 0x58, Backspace = 0x08;
    const uint CopyWhatIsThere = 0x00CC0020;

    [DllImport("user32.dll")] static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr window);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr canvas);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr canvas, IntPtr thing);
    [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr canvas, int[] header, uint usage, out IntPtr dots, IntPtr section, uint offset);
    [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr to, int x, int y, int width, int height, IntPtr from, int left, int top, uint how);

    public static string[] Changes(int left, int top, int width, int height, int seconds)
    {
        int[] dots;
        Func<int> look = Watch(left, top, width, height, out dots);
        int known = look();
        int[] former = (int[])dots.Clone();
        List<string> changes = new List<string>();
        Stopwatch clock = Stopwatch.StartNew();
        while (clock.Elapsed.TotalSeconds < seconds)
        {
            Thread.Sleep(50);
            int now = look();
            if (now == known) continue;
            known = now;
            int west = width, north = height, east = 0, south = 0;
            for (int at = 0; at < dots.Length; at++)
            {
                if (dots[at] == former[at]) continue;
                west = Math.Min(west, at % width); east = Math.Max(east, at % width);
                north = Math.Min(north, at / width); south = Math.Max(south, at / width);
            }
            Array.Copy(dots, former, dots.Length);
            changes.Add(string.Format("after {0:N1} s the picture changed from {1},{2} to {3},{4}", clock.Elapsed.TotalSeconds, west, north, east, south));
        }
        return changes.ToArray();
    }

    static Func<int> Watch(int left, int top, int width, int height, out int[] keptDots)
    {
        IntPtr screen = GetDC(IntPtr.Zero), canvas = CreateCompatibleDC(screen), kept;
        int[] header = { 40, width, -height, 1 | 32 << 16, 0, 0, 0, 0, 0, 0 };
        SelectObject(canvas, CreateDIBSection(canvas, header, 0, out kept, IntPtr.Zero, 0));
        int[] dots = keptDots = new int[width * height];
        return () =>
        {
            BitBlt(canvas, 0, 0, width, height, screen, left, top, CopyWhatIsThere);
            Marshal.Copy(kept, dots, 0, dots.Length);
            int sum = 17;
            foreach (int dot in dots) sum = unchecked(sum * 31 + dot);
            return sum;
        };
    }

    public static double[] Measure(int left, int top, int width, int height, int times)
    {
        int[] dots;
        Func<int> seen = Watch(left, top, width, height, out dots);
        double[] waits = new double[times];
        for (int at = 0; at < times; at++)
        {
            Thread.Sleep(150 + at * 37 % 90);
            byte key = at % 2 == 0 ? Letter : Backspace;
            int before = seen();
            Stopwatch clock = Stopwatch.StartNew();
            keybd_event(key, 0, 0, UIntPtr.Zero);
            while (seen() == before && clock.ElapsedMilliseconds < 5000) { }
            waits[at] = clock.Elapsed.TotalMilliseconds;
            keybd_event(key, 0, 2, UIntPtr.Zero);
        }
        Array.Sort(waits);
        return waits;
    }
}
