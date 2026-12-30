using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;

namespace MatrixDmo {

    // Pantalla principal: resolucion, frecuencia y modos disponibles.
    public static class Pantalla {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct DEVMODE {
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
            public ushort dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
            public uint dmFields;
            public int dmPositionX, dmPositionY;
            public uint dmDisplayOrientation, dmDisplayFixedOutput;
            public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
            public ushort dmLogPixels;
            public uint dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
            public uint dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
        }
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);

        static bool Leer(int i, out DEVMODE d) {
            d = new DEVMODE();
            d.dmSize = (ushort)Marshal.SizeOf(typeof(DEVMODE));
            return EnumDisplaySettings(null, i, ref d);
        }
        // { ancho, alto, Hz }
        public static int[] Actual() {
            DEVMODE d;
            if (!Leer(-1, out d)) throw new Exception("No se pudo leer la pantalla");
            return new int[] { (int)d.dmPelsWidth, (int)d.dmPelsHeight, (int)d.dmDisplayFrequency };
        }
        [StructLayout(LayoutKind.Sequential)] struct PUNTO { public int X, Y; }
        [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
        [DllImport("user32.dll")] static extern IntPtr MonitorFromPoint(PUNTO p, uint f);
        [DllImport("shcore.dll")] static extern int GetDpiForMonitor(IntPtr m, int tipo, out uint x, out uint y);

        // Escala de Windows en la pantalla principal, en % (100 = sin escalar).
        public static int Escala() {
            try {
                IntPtr antes = SetThreadDpiAwarenessContext((IntPtr)(-4));
                try {
                    uint x, y;
                    if (GetDpiForMonitor(MonitorFromPoint(new PUNTO(), 1), 0, out x, out y) != 0) return 100;
                    return (int)Math.Round(x * 100 / 96.0);
                } finally { if (antes != IntPtr.Zero) SetThreadDpiAwarenessContext(antes); }
            } catch (EntryPointNotFoundException) { return 100; } // Windows 10 anterior a 1607
        }
        public static string[] Modos() {
            List<string> l = new List<string>();
            DEVMODE d;
            for (int i = 0; Leer(i, out d); i++) {
                string s = d.dmPelsWidth + "x" + d.dmPelsHeight;
                if (!l.Contains(s)) l.Add(s);
            }
            return l.ToArray();
        }
    }

    // Barra de titulo oscura, a juego con la ventana.
    public static class Titulo {
        [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int n);
        public static void Oscuro(IntPtr h) {
            int si = 1;
            if (DwmSetWindowAttribute(h, 20, ref si, 4) != 0) DwmSetWindowAttribute(h, 19, ref si, 4); // 19: Windows 10 antiguo
            int redondas = 2;
            DwmSetWindowAttribute(h, 33, ref redondas, 4); // esquinas de Windows 11; en Windows 10 no hace nada
        }

        // Identidad propia en la barra de tareas, separada de PowerShell.
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SetCurrentProcessExplicitAppUserModelID(string id);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int modo);
        [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
        // Pone delante una ventana ya abierta, aunque este minimizada.
        public static bool Traer(IntPtr h) {
            if (IsIconic(h)) ShowWindow(h, 9);
            return SetForegroundWindow(h);
        }
        public static void Separar(string id) { SetCurrentProcessExplicitAppUserModelID(id); }

        [StructLayout(LayoutKind.Sequential)] struct RECTA { public int L, T, R, B; }
        [StructLayout(LayoutKind.Sequential)] struct MONITOR { public int Tam; public RECTA Todo, Util; public uint Marcas; }
        [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECTA r);
        [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h, uint f);
        [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr m, ref MONITOR i);

        // Pixeles que la ventana saca fuera de la zona util de su pantalla: izquierda, arriba, derecha, abajo.
        public static int[] Sobrante(IntPtr h) {
            RECTA v; MONITOR m = new MONITOR();
            m.Tam = Marshal.SizeOf(typeof(MONITOR));
            if (!GetWindowRect(h, out v) || !GetMonitorInfo(MonitorFromWindow(h, 2), ref m)) return new int[4];
            return new int[] { Math.Max(0, m.Util.L - v.L), Math.Max(0, m.Util.T - v.T), Math.Max(0, v.R - m.Util.R), Math.Max(0, v.B - m.Util.B) };
        }
    }

    // Busca el ejecutable por carpetas, con limite de profundidad y de tiempo.
    public static class Buscador {
        public static string Buscar(string[] raices, string exe, int profundidad, int msMax) {
            Stopwatch t = Stopwatch.StartNew();
            Queue<KeyValuePair<string, int>> q = new Queue<KeyValuePair<string, int>>();
            foreach (string r in raices) if (Directory.Exists(r)) q.Enqueue(new KeyValuePair<string, int>(r, 0));
            while (q.Count > 0 && t.ElapsedMilliseconds < msMax) {
                KeyValuePair<string, int> n = q.Dequeue();
                try {
                    string f = Path.Combine(n.Key, exe);
                    if (File.Exists(f)) return f;
                    if (n.Value >= profundidad) continue;
                    foreach (string d in Directory.GetDirectories(n.Key)) {
                        string b = Path.GetFileName(d).ToLowerInvariant();
                        if (b == "windows" || b == "programdata" || b == "node_modules" || b.StartsWith("$") || b.StartsWith(".")) continue;
                        if ((File.GetAttributes(d) & FileAttributes.ReparsePoint) != 0) continue;
                        q.Enqueue(new KeyValuePair<string, int>(d, n.Value + 1));
                    }
                } catch (UnauthorizedAccessException) { } catch (IOException) { }
            }
            return null;
        }
    }

    // NVIDIA: perfil por aplicacion del controlador (NVAPI DRS).
    public class Nvidia : IDisposable {
        [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)]
        static extern IntPtr Query(uint id);

        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int D0();
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int D1(IntPtr a);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int DOut(out IntPtr a);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int D2(IntPtr a, IntPtr b);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int D2Out(IntPtr a, IntPtr b, out IntPtr c);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int D3(IntPtr a, IntPtr b, IntPtr c);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int DFind(IntPtr a, IntPtr b, out IntPtr c, IntPtr d);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int DId(IntPtr a, IntPtr b, uint id);
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int DGet(IntPtr a, IntPtr b, uint id, IntPtr s);

        const int STR = 4096;            // NvAPI_UnicodeString
        const int PROFILE = 4116;        // NVDRS_PROFILE_V1
        const int APP = 12296;           // NVDRS_APPLICATION_V1
        const int SETTING = 12320;       // NVDRS_SETTING_V1
        public const uint FPS = 0x10835002;     // Max Frame Rate
        public const uint ENERGIA = 0x1057EB71; // Power management mode
        public const uint VSYNC = 0x00A879CF;   // Vertical sync
        public const int ENERGIA_MAXIMA = 1, VSYNC_ACTIVADO = 0x47814940;
        const int SETTING_NOT_FOUND = -160, PROFILE_NOT_FOUND = -163, EXE_NOT_FOUND = -166;

        IntPtr session;

        static T Fn<T>(uint id) where T : class {
            IntPtr p = Query(id);
            if (p == IntPtr.Zero) throw new Exception("El controlador NVIDIA no ofrece la funcion 0x" + id.ToString("X8"));
            return (T)(object)Marshal.GetDelegateForFunctionPointer(p, typeof(T));
        }
        static void Check(int s, string que) {
            if (s == -137) throw new Exception("NVIDIA pide permisos de administrador");
            if (s != 0) throw new Exception("NVIDIA: " + que + " (codigo " + s + ")");
        }
        static IntPtr Zero(int n) { IntPtr p = Marshal.AllocHGlobal(n); Marshal.Copy(new byte[n], 0, p, n); return p; }
        static void Str(IntPtr p, int off, string s) { Marshal.Copy(s.ToCharArray(), 0, IntPtr.Add(p, off), s.Length); }

        public Nvidia() {
            Check(Fn<D0>(0x0150E828)(), "Initialize");
            Check(Fn<DOut>(0x0694D52E)(out session), "CreateSession");
            Check(Fn<D1>(0x375DBD6B)(session), "LoadSettings");
        }
        public void Dispose() { if (session != IntPtr.Zero) { Fn<D1>(0xDAD9CFF8)(session); session = IntPtr.Zero; } }
        public void Guardar() { Check(Fn<D1>(0xFCBC7E14)(session), "SaveSettings"); }

        public IntPtr PerfilDeExe(string exe) {
            IntPtr n = Zero(STR), a = Zero(APP), h;
            try {
                Str(n, 0, exe);
                Marshal.WriteInt32(a, APP | (1 << 16));
                int s = Fn<DFind>(0xEEE566B2)(session, n, out h, a);
                if (s == EXE_NOT_FOUND) return IntPtr.Zero;
                Check(s, "FindApplicationByName");
                return h;
            } finally { Marshal.FreeHGlobal(n); Marshal.FreeHGlobal(a); }
        }
        public IntPtr PerfilPorNombre(string nombre) {
            IntPtr n = Zero(STR), h;
            try {
                Str(n, 0, nombre);
                int s = Fn<D2Out>(0x7E4A9A0B)(session, n, out h);
                if (s == PROFILE_NOT_FOUND) return IntPtr.Zero;
                Check(s, "FindProfileByName");
                return h;
            } finally { Marshal.FreeHGlobal(n); }
        }
        public string Nombre(IntPtr h) {
            IntPtr p = Zero(PROFILE);
            try {
                Marshal.WriteInt32(p, PROFILE | (1 << 16));
                Check(Fn<D3>(0x61CD6FD6)(session, h, p), "GetProfileInfo");
                return Marshal.PtrToStringUni(IntPtr.Add(p, 4));
            } finally { Marshal.FreeHGlobal(p); }
        }
        public IntPtr Crear(string nombre, string exe) {
            IntPtr h = PerfilPorNombre(nombre);
            IntPtr p = Zero(PROFILE), a = Zero(APP);
            try {
                if (h == IntPtr.Zero) {
                    Marshal.WriteInt32(p, PROFILE | (1 << 16));
                    Str(p, 4, nombre);
                    Marshal.WriteInt32(p, 4 + STR, 1); // GeForce
                    Check(Fn<D2Out>(0xCC176068)(session, p, out h), "CreateProfile");
                }
                Marshal.WriteInt32(a, APP | (1 << 16));
                Str(a, 8, exe);
                Str(a, 8 + STR, nombre);
                Check(Fn<D3>(0x4347A9DE)(session, h, a), "CreateApplication");
                return h;
            } finally { Marshal.FreeHGlobal(p); Marshal.FreeHGlobal(a); }
        }
        public void Borrar(IntPtr h) { Check(Fn<D2>(0x17093206)(session, h), "DeleteProfile"); }

        // -1 = el perfil no define un valor propio.
        public int Leer(IntPtr h, uint id) {
            IntPtr s = Zero(SETTING);
            try {
                Marshal.WriteInt32(s, SETTING | (1 << 16));
                int r = Fn<DGet>(0x73BF8338)(session, h, id, s);
                if (r == SETTING_NOT_FOUND) return -1;
                Check(r, "GetSetting");
                return Marshal.ReadInt32(s, 4108) != 0 ? -1 : Marshal.ReadInt32(s, 8220);
            } finally { Marshal.FreeHGlobal(s); }
        }
        public void Poner(IntPtr h, uint id, int valor) {
            IntPtr s = Zero(SETTING);
            try {
                Marshal.WriteInt32(s, SETTING | (1 << 16));
                Marshal.WriteInt32(s, 4100, unchecked((int)id));
                Marshal.WriteInt32(s, 8220, valor);
                Check(Fn<D3>(0x577DD202)(session, h, s), "SetSetting");
            } finally { Marshal.FreeHGlobal(s); }
        }
        public void Quitar(IntPtr h, uint id) {
            int r = Fn<DId>(0xE4A26362)(session, h, id);
            if (r != SETTING_NOT_FOUND) Check(r, "DeleteProfileSetting");
        }
    }

    // Intel: limite de fotogramas por aplicacion (Intel Graphics Control Library).
    public class Intel : IDisposable {
        [DllImport("ControlLib.dll", CallingConvention = CallingConvention.Cdecl)] static extern uint ctlInit(IntPtr args, out IntPtr h);
        [DllImport("ControlLib.dll", CallingConvention = CallingConvention.Cdecl)] static extern uint ctlClose(IntPtr h);
        [DllImport("ControlLib.dll", CallingConvention = CallingConvention.Cdecl)] static extern uint ctlEnumerateDevices(IntPtr h, ref uint n, [In, Out] IntPtr[] d);
        [DllImport("ControlLib.dll", CallingConvention = CallingConvention.Cdecl)] static extern uint ctlGetSupported3DCapabilities(IntPtr d, IntPtr caps);
        [DllImport("ControlLib.dll", CallingConvention = CallingConvention.Cdecl)] static extern uint ctlGetSet3DFeature(IntPtr d, IntPtr f);

        const int FRAME_LIMIT = 2, INT32 = 2;
        const int CAPS = 24, DETALLE = 72, GETSET = 56;

        IntPtr api;
        List<IntPtr> equipos = new List<IntPtr>(); // graficas que admiten limite por aplicacion
        public int Min, Max;

        static IntPtr Zero(int n) { IntPtr p = Marshal.AllocHGlobal(n); Marshal.Copy(new byte[n], 0, p, n); return p; }
        static void Check(uint r, string que) {
            if (r == 0x40000006) throw new Exception("Intel pide permisos de administrador");
            if (r != 0) throw new Exception("Intel: " + que + " (codigo 0x" + r.ToString("X8") + ")");
        }

        public Intel() {
            IntPtr a = Zero(36);
            try {
                Marshal.WriteInt32(a, 0, 36);
                Marshal.WriteInt32(a, 8, (1 << 16) | 1);
                Check(ctlInit(a, out api), "ctlInit");
            } finally { Marshal.FreeHGlobal(a); }
            uint n = 0;
            Check(ctlEnumerateDevices(api, ref n, null), "ctlEnumerateDevices");
            IntPtr[] d = new IntPtr[n];
            if (n > 0) Check(ctlEnumerateDevices(api, ref n, d), "ctlEnumerateDevices");
            foreach (IntPtr x in d) if (Admite(x)) equipos.Add(x);
        }
        public void Dispose() { if (api != IntPtr.Zero) { ctlClose(api); api = IntPtr.Zero; } }
        public bool Compatible { get { return equipos.Count > 0; } }

        bool Admite(IntPtr d) {
            IntPtr c = Zero(CAPS), l = IntPtr.Zero;
            try {
                Marshal.WriteInt32(c, 0, CAPS);
                if (ctlGetSupported3DCapabilities(d, c) != 0) return false;
                int n = Marshal.ReadInt32(c, 8);
                if (n <= 0 || n > 256) return false;
                l = Zero(n * DETALLE);
                Marshal.WriteIntPtr(c, 16, l);
                if (ctlGetSupported3DCapabilities(d, c) != 0) return false;
                for (int i = 0; i < n; i++) {
                    int o = i * DETALLE;
                    if (Marshal.ReadInt32(l, o) != FRAME_LIMIT) continue;
                    Min = Marshal.ReadInt32(l, o + 12);
                    Max = Marshal.ReadInt32(l, o + 16);
                    return Marshal.ReadInt32(l, o + 4) == INT32 && Marshal.ReadByte(l, o + 48) != 0;
                }
                return false;
            } finally { Marshal.FreeHGlobal(c); if (l != IntPtr.Zero) Marshal.FreeHGlobal(l); }
        }

        uint Llamar(IntPtr d, string exe, bool poner, ref bool activo, ref int fps) {
            IntPtr f = Zero(GETSET), s = Marshal.StringToHGlobalAnsi(exe);
            try {
                Marshal.WriteInt32(f, 0, GETSET);
                Marshal.WriteInt32(f, 8, FRAME_LIMIT);
                Marshal.WriteIntPtr(f, 16, s);
                Marshal.WriteByte(f, 24, (byte)exe.Length);
                Marshal.WriteByte(f, 25, (byte)(poner ? 1 : 0));
                Marshal.WriteInt32(f, 28, INT32);
                Marshal.WriteByte(f, 32, (byte)(activo ? 1 : 0));
                Marshal.WriteInt32(f, 36, fps);
                uint r = ctlGetSet3DFeature(d, f);
                if (r == 0 && !poner) { activo = Marshal.ReadByte(f, 32) != 0; fps = Marshal.ReadInt32(f, 36); }
                return r;
            } finally { Marshal.FreeHGlobal(f); Marshal.FreeHGlobal(s); }
        }
        // -1 = sin limite para esta aplicacion.
        public int LeerFps(string exe) {
            foreach (IntPtr d in equipos) {
                bool on = false; int fps = 0;
                if (Llamar(d, exe, false, ref on, ref fps) == 0 && on) return fps;
            }
            return -1;
        }
        public void PonerFps(string exe, int fps) {
            foreach (IntPtr d in equipos) { bool on = true; int v = fps; Check(Llamar(d, exe, true, ref on, ref v), "limite de FPS"); }
        }
        public void QuitarFps(string exe) {
            foreach (IntPtr d in equipos) { bool on = false; int v = Max > 0 ? Max : 60; Check(Llamar(d, exe, true, ref on, ref v), "quitar limite"); }
        }
    }
}
