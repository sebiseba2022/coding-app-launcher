import os
import sys
import subprocess
import tkinter as tk

# ==============================================================================
# CONFIGURARE APLICAȚII
# ==============================================================================
BRAVE_EXE = r"C:\Program Files\BraveSoftware\Brave-Browser\Application\brave.exe"
BRAVE_PROFILE = "--profile-directory=Facultate"

# Căi detectate pe sistemul tău (cu căi alternative de rezervă)
DOCKER_EXE = r"C:\Users\chitu\AppData\Local\Programs\DockerDesktop\Docker Desktop.exe"
DOCKER_FALLBACKS = [
    r"C:\Program Files\Docker\Docker\Docker Desktop.exe",
    os.path.expandvars(r"%USERPROFILE%\Desktop\Docker Desktop.lnk")
]

ANTIGRAVITY_EXE = r"C:\Users\chitu\AppData\Local\Programs\Antigravity IDE\Antigravity IDE.exe"
ANTIGRAVITY_FALLBACKS = [
    r"C:\Users\chitu\AppData\Local\Programs\antigravity\Antigravity.exe",
    r"C:\Program Files\AntigravityIDE\AntigravityIDE.exe",
    os.path.expandvars(r"%USERPROFILE%\Desktop\Antigravity.lnk")
]

GITHUB_EXE = os.path.expandvars(r"%USERPROFILE%\Desktop\GitHub.lnk")
GITHUB_FALLBACKS = [
    r"C:\Users\Chitu\Downloads\GitHub.exe",
    os.path.expandvars(r"%LOCALAPPDATA%\GitHubDesktop\GitHubDesktop.exe")
]

# Durata afișării iconiței/GIF-ului plutitor (3 secunde)
DISPLAY_DURATION_MS = 3000
# Fereastra de timp (primele 2 secunde) în care ESC oprește forțat lansarea
ABORT_WINDOW_MS = 2000

# ==============================================================================
# UTILITARE
# ==============================================================================
def resource_path(relative_path):
    """
    Returnează calea absolută către resurse (GIF/imagini),
    compatibil atât în modul script cât și după compilare cu PyInstaller.
    """
    if hasattr(sys, "_MEIPASS"):
        return os.path.join(sys._MEIPASS, relative_path)
    return os.path.join(os.path.dirname(os.path.abspath(__file__)), relative_path)

def launch_app(target_path, fallbacks=None, args=None):
    """Lansează o aplicație căutând calea primară sau alternativele."""
    candidates = [target_path] + (fallbacks or [])
    for path in candidates:
        if path and os.path.exists(path):
            try:
                if path.lower().endswith(".lnk") or not args:
                    os.startfile(path)
                else:
                    subprocess.Popen([path] + args)
                return True
            except Exception:
                pass
    return False

def launch_all_apps():
    """Lansează automat toate aplicațiile configurate."""
    apps = [
        (BRAVE_EXE, [BRAVE_EXE], [BRAVE_PROFILE]),
        (DOCKER_EXE, DOCKER_FALLBACKS, None),
        (ANTIGRAVITY_EXE, ANTIGRAVITY_FALLBACKS, None),
        (GITHUB_EXE, GITHUB_FALLBACKS, None)
    ]
    for main_path, fallbacks, args in apps:
        launch_app(main_path, fallbacks, args)

# ==============================================================================
# FLOATING GIF SPLASH (FĂRĂ FEREASTRĂ / CHROME)
# ==============================================================================
class FloatingGifSplash:
    def __init__(self, root):
        self.root = root

        # Fără ramă de fereastră (fără bară de titlu, butoane, chenar)
        self.root.overrideredirect(True)
        # Menține iconița plutitoare deasupra altor ferestre
        self.root.attributes("-topmost", True)
        self.root.configure(bg="#000000")

        # Setează iconița dacă fișierul coding_begin.ico există
        ico_file = resource_path("coding_begin.ico")
        if os.path.exists(ico_file):
            try:
                self.root.iconbitmap(ico_file)
            except Exception:
                pass

        # Încărcare cadre GIF animat
        self.gif_path = resource_path("coding_begin.gif")
        self.frames = []
        self.frame_index = 0
        self.load_gif_frames()

        if self.frames:
            w = self.frames[0].width()
            h = self.frames[0].height()
        else:
            w, h = 380, 380

        banner_h = 36
        total_h = h + banner_h

        # Centrare pe ecran
        sw = self.root.winfo_screenwidth()
        sh = self.root.winfo_screenheight()
        x = (sw - w) // 2
        y = (sh - total_h) // 2
        self.root.geometry(f"{w}x{total_h}+{x}+{y}")

        self.aborted = False
        self.can_abort = True
        self.launch_timer_id = None

        # GIF-ul animat
        if self.frames:
            self.label = tk.Label(
                self.root,
                image=self.frames[0],
                bd=0,
                highlightthickness=0,
                bg="#000000"
            )
            self.label.pack(fill="both", expand=True)
            self.animate_gif()

        # Mesaj status / oprire forțată sub GIF
        self.status_label = tk.Label(
            self.root,
            text="Apasă ESC în primele 2s pentru oprire forțată",
            font=("Segoe UI", 9, "bold"),
            fg="#9CA3AF",
            bg="#000000",
            height=2
        )
        self.status_label.pack(fill="x", side="bottom")

        # Asigură focusul ferestrei pentru captarea imediată a tastei ESC
        self.root.lift()
        self.root.focus_force()

        # În primele 2 secunde, tasta ESC oprește forțat lansarea
        self.root.bind("<Escape>", self.on_escape_pressed)
        self.root.bind("<Button-1>", lambda e: self.finish_and_launch() if not self.aborted else None)

        # După 2 secunde, fereastra de oprire forțată se închide
        self.root.after(ABORT_WINDOW_MS, self.disable_abort_window)

        # După durata configurată (3 secunde), închide splash-ul și deschide aplicațiile
        self.launch_timer_id = self.root.after(DISPLAY_DURATION_MS, self.finish_and_launch)

    def load_gif_frames(self):
        if not os.path.exists(self.gif_path):
            return
        idx = 0
        while True:
            try:
                frame = tk.PhotoImage(file=self.gif_path, format=f"gif -index {idx}")
                self.frames.append(frame)
                idx += 1
            except Exception:
                break

    def animate_gif(self):
        if not self.frames or not self.root.winfo_exists():
            return
        self.frame_index = (self.frame_index + 1) % len(self.frames)
        self.label.configure(image=self.frames[self.frame_index])
        self.root.after(70, self.animate_gif)

    def disable_abort_window(self):
        if self.aborted or not self.root.winfo_exists():
            return
        self.can_abort = False
        self.status_label.configure(text="🚀 Se lansează aplicațiile...", fg="#00FFA3")

    def on_escape_pressed(self, event=None):
        if not self.can_abort or self.aborted:
            return
        self.aborted = True
        if self.launch_timer_id is not None:
            try:
                self.root.after_cancel(self.launch_timer_id)
            except Exception:
                pass
            self.launch_timer_id = None
        self.status_label.configure(
            text="⛔ OPRIRE FORȚATĂ — Lansare anulată!",
            fg="#EF4444"
        )
        self.root.after(900, self.close_without_launch)

    def close_without_launch(self):
        try:
            self.root.destroy()
        except Exception:
            pass

    def finish_and_launch(self):
        if self.aborted:
            return
        # Distruge fereastra plutitoare
        try:
            self.root.destroy()
        except Exception:
            pass
        # Lansează automat toate aplicațiile
        launch_all_apps()

# ==============================================================================
# MAIN
# ==============================================================================
if __name__ == "__main__":
    root = tk.Tk()
    app = FloatingGifSplash(root)
    root.mainloop()
