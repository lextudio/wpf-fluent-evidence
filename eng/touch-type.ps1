# One-finger touch injection (user32 InjectTouchInput). Dot-sourced by touch.ps1 and combo-touch.ps1; the collection runs
# them several times in one session, so the type is defined only once.
if (-not ('Touch' -as [type])) { Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Threading;
public static class Touch {
  [StructLayout(LayoutKind.Sequential)] struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] struct POINTER_INFO { public int type; public uint id, frameId; public int flags; public IntPtr source, hwnd; public POINT ptPix, ptHim, ptPixRaw, ptHimRaw; public uint time, hist; public int inputData; public uint keys; public ulong perf; public int button; }
  [StructLayout(LayoutKind.Sequential)] struct POINTER_TOUCH_INFO { public POINTER_INFO p; public int touchFlags, touchMask; public RECT contact, contactRaw; public uint orientation, pressure; }
  [DllImport("user32.dll", SetLastError=true)] static extern bool InitializeTouchInjection(uint max, int mode);
  [DllImport("user32.dll", SetLastError=true)] static extern bool InjectTouchInput(uint count, [In] POINTER_TOUCH_INFO[] c);
  static bool Send(int x, int y, int flags) {
    var t = new POINTER_TOUCH_INFO(); t.p.type = 2; t.p.id = 0; t.p.flags = flags; t.p.ptPix = new POINT { X = x, Y = y };
    t.touchMask = 7; t.contact = new RECT { L = x - 2, T = y - 2, R = x + 2, B = y + 2 }; t.orientation = 90; t.pressure = 32000;
    return InjectTouchInput(1, new[] { t });
  }
  public static string Tap(int x, int y) {
    if (!InitializeTouchInjection(1, 1)) return "init failed " + Marshal.GetLastWin32Error();
    if (!Send(x, y, 0x00010000 | 0x2 | 0x4)) return "down failed " + Marshal.GetLastWin32Error();
    Thread.Sleep(80);
    if (!Send(x, y, 0x00040000)) return "up failed " + Marshal.GetLastWin32Error();
    return "ok";
  }
  public static string Drag(int x, int y0, int y1) {
    if (!InitializeTouchInjection(1, 1)) return "init failed " + Marshal.GetLastWin32Error();
    if (!Send(x, y0, 0x00010000 | 0x2 | 0x4)) return "down failed " + Marshal.GetLastWin32Error();
    for (int i = 1; i <= 20; i++) { Thread.Sleep(16); if (!Send(x, y0 + (y1 - y0) * i / 20, 0x00020000 | 0x2 | 0x4)) return "move failed " + Marshal.GetLastWin32Error(); }
    Thread.Sleep(16); if (!Send(x, y1, 0x00040000)) return "up failed " + Marshal.GetLastWin32Error();
    return "ok";
  }
}
'@ }
