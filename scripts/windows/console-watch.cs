using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class ConsoleWatch
{
    const uint EveryProcess = 2;
    const int LongestText = 260, LongestLine = 12, PauseMs = 20;
    static readonly string[] WindowsOfConsoles = { "ConsoleWindowClass", "CASCADIA_HOSTING_WINDOW_CLASS" };
    static readonly string[] ProgramsOfConsoles = { "cmd.exe", "conhost.exe", "openconsole.exe", "windowsterminal.exe" };
    static readonly string[] ProgramsOfVlad = { "vlad.exe", "vlad-window.exe" };
    static readonly HashSet<IntPtr> known = new HashSet<IntPtr>();
    static readonly SortedSet<string> begunByVlad = new SortedSet<string>();
    static readonly List<string> seen = new List<string>();

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct Entry
    {
        public int Size, Usage, Id;
        public IntPtr Heap;
        public int Module, Threads, Parent, Priority, Flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = LongestText)] public string Name;
    }

    delegate bool Visitor(IntPtr window, IntPtr given);

    [DllImport("user32.dll")] static extern bool EnumWindows(Visitor visitor, IntPtr given);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out int process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr window, StringBuilder text, int room);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr window, StringBuilder text, int room);
    [DllImport("kernel32.dll")] static extern IntPtr CreateToolhelp32Snapshot(uint what, int process);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool Process32FirstW(IntPtr snapshot, ref Entry entry);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool Process32NextW(IntPtr snapshot, ref Entry entry);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);

    public static void Begin()
    {
        foreach (IntPtr window in ConsoleWindows()) known.Add(window);
        new Thread(() => { while (true) { Look(); Thread.Sleep(PauseMs); } }) { IsBackground = true }.Start();
    }

    public static string[] Seen() { lock (seen) return seen.ToArray(); }

    public static string[] BegunByVlad() { lock (seen) return begunByVlad.ToArray(); }

    public static int InFront() { return OwnerOf(GetForegroundWindow()); }

    public static string DescribeInFront() { return Describe(GetForegroundWindow(), Processes()); }

    static void Look()
    {
        Dictionary<int, Entry> processes = Processes();
        List<IntPtr> arrived = ConsoleWindows().Where(window => !known.Contains(window)).ToList();
        lock (seen)
        {
            foreach (int process in processes.Keys)
            {
                string[] line = LineOf(process, processes);
                if (line.Skip(1).Any(name => ProgramsOfVlad.Contains(name))) begunByVlad.Add(line[0]);
            }
            foreach (IntPtr window in arrived)
            {
                known.Add(window);
                seen.Add("a console window appeared: " + Describe(window, processes));
                foreach (Entry one in processes.Values.Where(one => ProgramsOfConsoles.Contains(one.Name.ToLowerInvariant())))
                    seen.Add("  " + one.Id + ": " + string.Join(" < ", LineOf(one.Id, processes)));
            }
        }
    }

    static List<IntPtr> ConsoleWindows()
    {
        List<IntPtr> found = new List<IntPtr>();
        EnumWindows((window, given) =>
        {
            if (IsWindowVisible(window) && WindowsOfConsoles.Contains(Read(window, GetClassNameW))) found.Add(window);
            return true;
        }, IntPtr.Zero);
        return found;
    }

    static string Describe(IntPtr window, Dictionary<int, Entry> processes)
    {
        int owner = OwnerOf(window);
        return "'" + Read(window, GetWindowTextW) + "' of process " + owner + ", " + string.Join(" < ", LineOf(owner, processes));
    }

    static int OwnerOf(IntPtr window)
    {
        int owner;
        GetWindowThreadProcessId(window, out owner);
        return owner;
    }

    static string Read(IntPtr window, Func<IntPtr, StringBuilder, int, int> reader)
    {
        StringBuilder text = new StringBuilder(LongestText);
        reader(window, text, LongestText);
        return text.ToString();
    }

    static string[] LineOf(int process, Dictionary<int, Entry> processes)
    {
        List<string> line = new List<string>();
        Entry one;
        for (int at = process; line.Count < LongestLine && at != 0 && processes.TryGetValue(at, out one); at = one.Parent) line.Add(one.Name.ToLowerInvariant());
        return line.ToArray();
    }

    static Dictionary<int, Entry> Processes()
    {
        Dictionary<int, Entry> found = new Dictionary<int, Entry>();
        IntPtr snapshot = CreateToolhelp32Snapshot(EveryProcess, 0);
        Entry entry = new Entry { Size = Marshal.SizeOf(typeof(Entry)) };
        for (bool isThere = Process32FirstW(snapshot, ref entry); isThere; isThere = Process32NextW(snapshot, ref entry)) found[entry.Id] = entry;
        CloseHandle(snapshot);
        return found;
    }
}
