using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Microsoft.Win32.SafeHandles;

public sealed class PseudoConsole : IDisposable
{
    const int ExtendedStart = 0x00080000, OwnStandardHandles = 0x100, StillOpenMs = 500;
    static readonly IntPtr AttributeOfPseudoConsole = (IntPtr)0x00020016;

    [StructLayout(LayoutKind.Sequential)] struct Size { public short Columns, Rows; }

    [StructLayout(LayoutKind.Sequential)]
    struct Start
    {
        public int Length;
        public IntPtr Reserved, Desktop, Title;
        public int X, Y, Width, Height, Columns, Rows, Fill, Flags;
        public short Show, ReservedLength;
        public IntPtr ReservedBytes, Input, Output, Error, Attributes;
    }

    [StructLayout(LayoutKind.Sequential)] struct Begun { public IntPtr Process, Thread; public int ProcessId, ThreadId; }

    [DllImport("kernel32.dll", SetLastError = true)] static extern bool CreatePipe(out SafeFileHandle reading, out SafeFileHandle writing, IntPtr security, int size);
    [DllImport("kernel32.dll")] static extern int CreatePseudoConsole(Size size, SafeFileHandle input, SafeFileHandle output, uint flags, out IntPtr console);
    [DllImport("kernel32.dll")] static extern void ClosePseudoConsole(IntPtr console);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool InitializeProcThreadAttributeList(IntPtr list, int count, int flags, ref IntPtr size);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool UpdateProcThreadAttribute(IntPtr list, uint flags, IntPtr attribute, IntPtr value, IntPtr size, IntPtr previous, IntPtr returned);
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool CreateProcessW(string program, StringBuilder line, IntPtr process, IntPtr thread, bool inherits, int flags, IntPtr surroundings, string folder, ref Start start, out Begun begun);
    [DllImport("kernel32.dll")] static extern bool SetConsoleCtrlHandler(IntPtr handler, bool isAdded);
    [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint milliseconds);
    [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr process, uint code);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);

    readonly IntPtr console;
    readonly Begun begun;
    readonly FileStream keyboard;
    readonly Thread listener;
    readonly MemoryStream heard = new MemoryStream();

    public PseudoConsole(string line, short columns, short rows)
    {
        SafeFileHandle typed, typing, shown, showing;
        Demand(CreatePipe(out typed, out typing, IntPtr.Zero, 0));
        Demand(CreatePipe(out shown, out showing, IntPtr.Zero, 0));
        int outcome = CreatePseudoConsole(new Size { Columns = columns, Rows = rows }, typed, showing, 0, out console);
        if (outcome != 0) throw new Win32Exception(outcome);
        typed.Dispose();
        showing.Dispose();
        keyboard = new FileStream(typing, FileAccess.Write, 1);
        listener = new Thread(() => Listen(new FileStream(shown, FileAccess.Read, 1))) { IsBackground = true };
        listener.Start();

        IntPtr size = IntPtr.Zero;
        InitializeProcThreadAttributeList(IntPtr.Zero, 1, 0, ref size);
        Start start = new Start { Length = Marshal.SizeOf(typeof(Start)), Flags = OwnStandardHandles, Attributes = Marshal.AllocHGlobal(size) };
        Demand(InitializeProcThreadAttributeList(start.Attributes, 1, 0, ref size));
        Demand(UpdateProcThreadAttribute(start.Attributes, 0, AttributeOfPseudoConsole, console, (IntPtr)IntPtr.Size, IntPtr.Zero, IntPtr.Zero));
        SetConsoleCtrlHandler(IntPtr.Zero, false);
        Demand(CreateProcessW(null, new StringBuilder(line), IntPtr.Zero, IntPtr.Zero, false, ExtendedStart, IntPtr.Zero, null, ref start, out begun));
    }

    public string Said { get { lock (heard) return Encoding.UTF8.GetString(heard.ToArray()); } }

    public void Type(string text)
    {
        byte[] bytes = Encoding.UTF8.GetBytes(text);
        keyboard.Write(bytes, 0, bytes.Length);
        keyboard.Flush();
    }

    public bool EndsWithin(int milliseconds) { return WaitForSingleObject(begun.Process, (uint)milliseconds) == 0; }

    public void Dispose()
    {
        if (!EndsWithin(0)) TerminateProcess(begun.Process, 1);
        Thread.Sleep(StillOpenMs);
        ClosePseudoConsole(console);
        listener.Join(5000);
        keyboard.Dispose();
        CloseHandle(begun.Thread);
        CloseHandle(begun.Process);
    }

    void Listen(FileStream shown)
    {
        byte[] piece = new byte[65536];
        try
        {
            for (int count = shown.Read(piece, 0, piece.Length); count > 0; count = shown.Read(piece, 0, piece.Length))
                lock (heard) heard.Write(piece, 0, count);
        }
        catch (IOException) { }
    }

    static void Demand(bool isDone) { if (!isDone) throw new Win32Exception(Marshal.GetLastWin32Error()); }
}
