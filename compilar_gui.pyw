import io
import os
import sys
import json
import shutil
import zipfile
import tempfile
import subprocess
import threading
import urllib.request
import tkinter as tk
from tkinter import filedialog, messagebox, scrolledtext

ROOT = os.path.dirname(os.path.abspath(__file__))
REPO_ZIP_URLS = (
    "https://github.com/tic13/rally-x-gx4000/archive/refs/heads/main.zip",
    "https://github.com/tic13/rally-x-gx4000/archive/refs/heads/master.zip",
)
BUILD_SCRIPT = os.path.join(ROOT, "tools", "build.py")
BUILD_DIR = os.path.join(ROOT, "build")
OUT_DIR = os.path.join(ROOT, "CARTUCHOS_LISTOS")
AUTO_ASM_DIR = os.path.join(BUILD_DIR, "_sjasmplus")
GITHUB_RELEASES_API = "https://api.github.com/repos/z00m128/sjasmplus/releases/latest"


def find_local_sjasmplus():
    env_path = os.environ.get("SJASMPLUS")
    if env_path and os.path.isfile(env_path):
        return env_path

    for base in (AUTO_ASM_DIR, ROOT):
        if os.path.isdir(base):
            for dirpath, _, filenames in os.walk(base):
                for fn in filenames:
                    if fn.lower() == "sjasmplus.exe":
                        return os.path.join(dirpath, fn)

    found = shutil.which("sjasmplus")
    if found:
        return found
    return None


class RallyXBuilderApp(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Rally-X / New Rally-X — Compilador GX4000")
        self.geometry("630x475")
        self.resizable(False, False)

        self.rx_path = tk.StringVar()
        self.nrx_path = tk.StringVar()
        self.asm_path = tk.StringVar(value=find_local_sjasmplus() or "(automático al compilar)")

        self._build_ui()

    def _build_ui(self):
        pad = {"padx": 12, "pady": 6}

        f_asm = tk.LabelFrame(self, text="1. Ensamblador sjasmplus (se descarga solo si falta)", padx=10, pady=8)
        f_asm.pack(fill="x", **pad)

        tk.Entry(f_asm, textvariable=self.asm_path, width=55).pack(side="left", padx=(0, 6))
        tk.Button(f_asm, text="Buscar .exe...", command=self._pick_asm).pack(side="left")

        f_roms = tk.LabelFrame(
            self,
            text="2. Selecciona carpeta descomprimida o .zip de MAME (uno o ambos)",
            padx=10,
            pady=8,
        )
        f_roms.pack(fill="x", **pad)

        row1 = tk.Frame(f_roms)
        row1.pack(fill="x", pady=4)
        tk.Label(row1, text="Rally-X:", width=11, anchor="w").pack(side="left")
        tk.Entry(row1, textvariable=self.rx_path, width=36).pack(side="left", padx=(0, 6))
        tk.Button(row1, text="Carpeta...", command=lambda: self._pick_dir(self.rx_path)).pack(side="left", padx=2)
        tk.Button(row1, text=".ZIP...", command=lambda: self._pick_zip(self.rx_path)).pack(side="left")

        row2 = tk.Frame(f_roms)
        row2.pack(fill="x", pady=4)
        tk.Label(row2, text="New Rally-X:", width=11, anchor="w").pack(side="left")
        tk.Entry(row2, textvariable=self.nrx_path, width=36).pack(side="left", padx=(0, 6))
        tk.Button(row2, text="Carpeta...", command=lambda: self._pick_dir(self.nrx_path)).pack(side="left", padx=2)
        tk.Button(row2, text=".ZIP...", command=lambda: self._pick_zip(self.nrx_path)).pack(side="left")

        self.btn_build = tk.Button(
            self,
            text="Compilar automáticamente (.CPR)",
            font=("Segoe UI", 10, "bold"),
            bg="#1f6feb",
            fg="white",
            height=2,
            command=self._start_build,
        )
        self.btn_build.pack(fill="x", padx=12, pady=8)

        f_log = tk.LabelFrame(self, text="Registro automático", padx=8, pady=6)
        f_log.pack(fill="both", expand=True, **pad)

        self.log_box = scrolledtext.ScrolledText(f_log, height=10, state="disabled", font=("Consolas", 9))
        self.log_box.pack(fill="both", expand=True)

    def _log(self, text):
        self.after(0, self._append_log, text)

    def _append_log(self, text):
        self.log_box.configure(state="normal")
        self.log_box.insert("end", text + "\n")
        self.log_box.see("end")
        self.log_box.configure(state="disabled")

    def _pick_asm(self):
        p = filedialog.askopenfilename(
            title="Selecciona sjasmplus.exe",
            filetypes=[("Ejecutable", "*.exe"), ("Todos los archivos", "*.*")],
        )
        if p:
            self.asm_path.set(p)

    def _pick_dir(self, var):
        p = filedialog.askdirectory(title="Selecciona la carpeta con las ROMs")
        if p:
            var.set(p)

    def _pick_zip(self, var):
        p = filedialog.askopenfilename(
            title="Selecciona el archivo .zip del romset de MAME",
            filetypes=[("Archivo ZIP", "*.zip")],
        )
        if p:
            var.set(p)

    def _download_json(self, url):
        req = urllib.request.Request(
            url,
            headers={
                "User-Agent": "rally-x-gx4000-auto-builder",
                "Accept": "application/vnd.github+json",
            },
        )
        with urllib.request.urlopen(req, timeout=20) as resp:
            return json.loads(resp.read().decode("utf-8"))

    def _download_bytes(self, url):
        req = urllib.request.Request(
            url,
            headers={"User-Agent": "rally-x-gx4000-auto-builder"},
        )
        with urllib.request.urlopen(req, timeout=60) as resp:
            return resp.read()

    def _ensure_repo_sources(self):
        if os.path.isfile(BUILD_SCRIPT) and os.path.isfile(os.path.join(ROOT, "src", "main.asm")):
            self._log("[OK] Código fuente del proyecto encontrado.")
            return

        self._log("[INFO] Descargando código fuente de rally-x-gx4000 desde GitHub...")
        blob = None
        for url in REPO_ZIP_URLS:
            try:
                blob = self._download_bytes(url)
                break
            except Exception:
                continue

        if not blob:
            raise RuntimeError(
                "No se pudo descargar el repositorio desde GitHub. Comprueba tu conexión a Internet."
            )

        with tempfile.TemporaryDirectory() as tmp_repo:
            with zipfile.ZipFile(io.BytesIO(blob), "r") as zf:
                zf.extractall(tmp_repo)

            entries = [os.path.join(tmp_repo, d) for d in os.listdir(tmp_repo)]
            dirs = [d for d in entries if os.path.isdir(d)]
            src_root = dirs[0] if len(dirs) == 1 else tmp_repo

            for item in os.listdir(src_root):
                if item in ("COMPILAR.bat", "compilar_gui.pyw"):
                    continue
                s = os.path.join(src_root, item)
                d = os.path.join(ROOT, item)
                if os.path.isdir(s):
                    shutil.copytree(s, d, dirs_exist_ok=True)
                else:
                    shutil.copy2(s, d)

        if not os.path.isfile(BUILD_SCRIPT):
            raise RuntimeError("Se descargó el repositorio pero no se encontró tools/build.py.")

        self._log("[OK] Código fuente descargado y listo.")

    def _ensure_pillow(self):
        try:
            import PIL  # noqa: F401
            self._log("[OK] Pillow disponible.")
            return True
        except ImportError:
            self._log("[INFO] Instalando Pillow automáticamente...")
            res = subprocess.run(
                [sys.executable, "-m", "pip", "install", "pillow"],
                capture_output=True,
                text=True,
            )
            if res.returncode == 0:
                self._log("[OK] Pillow instalado.")
                return True
            self._log("[ERROR] No se pudo instalar Pillow:\n" + res.stderr)
            return False

    def _ensure_sjasmplus(self):
        cur = self.asm_path.get().strip()
        if cur and os.path.isfile(cur):
            return cur

        local = find_local_sjasmplus()
        if local:
            self.after(0, self.asm_path.set, local)
            self._log(f"[OK] sjasmplus encontrado en: {local}")
            return local

        self._log("[INFO] Descargando última versión de sjasmplus para Windows desde GitHub...")
        rel = self._download_json(GITHUB_RELEASES_API)
        assets = rel.get("assets", [])

        win_asset = None
        for a in assets:
            name = a.get("name", "").lower()
            if "win" in name and (name.endswith(".zip") or name.endswith(".exe")):
                win_asset = a
                break
        if not win_asset:
            for a in assets:
                name = a.get("name", "").lower()
                if name.endswith(".zip") or name.endswith(".exe"):
                    win_asset = a
                    break

        if not win_asset:
            raise RuntimeError("No se encontró ningún paquete binario de sjasmplus en la última release.")

        os.makedirs(AUTO_ASM_DIR, exist_ok=True)
        asset_name = win_asset["name"]
        dl_url = win_asset["browser_download_url"]
        self._log(f"[INFO] Descargando {asset_name}...")
        blob = self._download_bytes(dl_url)

        if asset_name.lower().endswith(".exe"):
            target_exe = os.path.join(AUTO_ASM_DIR, "sjasmplus.exe")
            with open(target_exe, "wb") as f:
                f.write(blob)
        else:
            with zipfile.ZipFile(io.BytesIO(blob), "r") as zf:
                zf.extractall(AUTO_ASM_DIR)
            target_exe = find_local_sjasmplus()

        if not target_exe or not os.path.isfile(target_exe):
            raise RuntimeError("Se descargó sjasmplus pero no se localizó sjasmplus.exe dentro del paquete.")

        self.after(0, self.asm_path.set, target_exe)
        self._log(f"[OK] sjasmplus listo en: {target_exe}")
        return target_exe

    def _prepare_romdir(self, path, tmp_root, game):
        if os.path.isdir(path):
            return path
        if os.path.isfile(path) and path.lower().endswith(".zip"):
            dest = os.path.join(tmp_root, game)
            os.makedirs(dest, exist_ok=True)
            with zipfile.ZipFile(path, "r") as zf:
                zf.extractall(dest)
            return dest
        raise RuntimeError(f"Ruta no válida para {game}: {path}")

    def _start_build(self):
        rx = self.rx_path.get().strip()
        nrx = self.nrx_path.get().strip()

        if not rx and not nrx:
            messagebox.showwarning("Faltan datos", "Selecciona al menos la carpeta o .zip de Rally-X o New Rally-X.")
            return

        self.btn_build.configure(state="disabled")
        threading.Thread(target=self._run_worker, args=(rx, nrx), daemon=True).start()

    def _run_worker(self, rx, nrx):
        try:
            self._ensure_repo_sources()

            if not self._ensure_pillow():
                return

            asm = self._ensure_sjasmplus()
            env = os.environ.copy()
            env["SJASMPLUS"] = asm

            targets = []
            if rx:
                targets.append(("rallyx", rx))
            if nrx:
                targets.append(("nrallyx", nrx))

            os.makedirs(OUT_DIR, exist_ok=True)
            built_files = []

            with tempfile.TemporaryDirectory() as tmp_root:
                for game, src_path in targets:
                    self._log(f"\n--- Compilando {game} ---")
                    romdir = self._prepare_romdir(src_path, tmp_root, game)
                    proc = subprocess.run(
                        [sys.executable, BUILD_SCRIPT, romdir, game],
                        cwd=ROOT,
                        env=env,
                        capture_output=True,
                        text=True,
                    )
                    if proc.stdout.strip():
                        self._log(proc.stdout.strip())
                    if proc.returncode != 0:
                        self._log(proc.stderr.strip())
                        raise RuntimeError(
                            f"Error compilando {game}. Comprueba que el ZIP/carpeta contiene todos los archivos requeridos."
                        )

                    cpr_src = os.path.join(BUILD_DIR, f"{game}_gx4000.cpr")
                    cpr_dst = os.path.join(OUT_DIR, f"{game}_gx4000.cpr")
                    shutil.copy2(cpr_src, cpr_dst)
                    built_files.append(cpr_dst)
                    self._log(f"[OK] Generado: {cpr_dst}")

            self._log("\n¡Proceso completado con éxito!")
            if sys.platform.startswith("win"):
                os.startfile(OUT_DIR)
            self.after(
                0,
                lambda: messagebox.showinfo(
                    "Cartucho(s) listo(s)",
                    "Compilación completada.\n\nArchivos guardados en:\n" + "\n".join(built_files),
                ),
            )
        except Exception as exc:
            self._log(f"[ERROR] {exc}")
            self.after(0, lambda e=str(exc): messagebox.showerror("Error", e))
        finally:
            self.after(0, lambda: self.btn_build.configure(state="normal"))


if __name__ == "__main__":
    app = RallyXBuilderApp()
    app.mainloop()
