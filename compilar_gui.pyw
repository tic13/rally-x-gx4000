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
CONFIG_FILE = os.path.join(ROOT, "compilar_gui_config.json")
REPO_ZIP_URLS = (
    "https://github.com/tic13/rally-x-gx4000/archive/refs/heads/main.zip",
    "https://github.com/tic13/rally-x-gx4000/archive/refs/heads/master.zip",
)
BUILD_SCRIPT = os.path.join(ROOT, "tools", "build.py")
MANUAL_SCRIPT = os.path.join(ROOT, "manual", "make_manual.py")
MANUAL_IMG_DIR = os.path.join(ROOT, "manual", "img")
BUILD_DIR = os.path.join(ROOT, "build")
OUT_DIR = os.path.join(ROOT, "CARTUCHOS_LISTOS")
AUTO_ASM_DIR = os.path.join(BUILD_DIR, "_sjasmplus")
GITHUB_RELEASES_API = "https://api.github.com/repos/z00m128/sjasmplus/releases/latest"

LANG_OPTIONS = {
    "Español": "es",
    "English": "en",
}
LANG_LABELS = {v: k for k, v in LANG_OPTIONS.items()}

TEXTS = {
    "es": {
        "window_title": "Rally-X / New Rally-X — Compilador GX4000",
        "lang_label": "Idioma / Language:",
        "asm_default": "(automático al compilar)",
        "f_asm": "1. Ensamblador sjasmplus (se descarga solo si falta)",
        "btn_browse_exe": "Buscar .exe...",
        "f_roms": "2. Selecciona carpeta descomprimida o .zip de MAME (uno o ambos)",
        "lbl_rx": "Rally-X:",
        "lbl_nrx": "New Rally-X:",
        "btn_dir": "Carpeta...",
        "btn_zip": ".ZIP...",
        "btn_build": "Compilar automáticamente (.CPR)",
        "btn_manual": "Generar manual PDF (ES/EN)",
        "f_log": "Registro automático",
        "dlg_pick_asm": "Selecciona sjasmplus.exe",
        "ft_exe": "Ejecutable",
        "ft_all": "Todos los archivos",
        "dlg_pick_dir": "Selecciona la carpeta con las ROMs",
        "dlg_pick_zip": "Selecciona el archivo .zip del romset de MAME",
        "ft_zip": "Archivo ZIP",
        "warn_missing_roms_title": "Faltan datos",
        "warn_missing_roms_msg": "Selecciona al menos la carpeta o .zip de Rally-X o New Rally-X.",
        "log_repo_found": "[OK] Código fuente del proyecto encontrado.",
        "log_repo_downloading": "[INFO] Descargando código fuente de rally-x-gx4000 desde GitHub...",
        "err_repo_download": "No se pudo descargar el repositorio desde GitHub. Comprueba tu conexión a Internet.",
        "err_repo_no_build": "Se descargó el repositorio pero no se encontró tools/build.py.",
        "log_repo_ready": "[OK] Código fuente descargado y listo.",
        "log_pkg_ok": "[OK] {pkg} disponible.",
        "log_pkg_installing": "[INFO] Instalando {pkg} automáticamente...",
        "log_pkg_installed": "[OK] {pkg} instalado.",
        "log_pkg_err": "[ERROR] No se pudo instalar {pkg}:\n{err}",
        "log_asm_found": "[OK] sjasmplus encontrado en: {path}",
        "log_asm_downloading": "[INFO] Descargando última versión de sjasmplus para Windows desde GitHub...",
        "err_asm_no_asset": "No se encontró ningún paquete binario de sjasmplus en la última release.",
        "log_asm_dl_file": "[INFO] Descargando {name}...",
        "err_asm_not_found": "Se descargó sjasmplus pero no se localizó sjasmplus.exe dentro del paquete.",
        "log_asm_ready": "[OK] sjasmplus listo en: {path}",
        "err_invalid_path": "Ruta no válida para {game}: {path}",
        "log_compiling": "\n--- Compilando {game} ---",
        "err_compiling": "Error compilando {game}. Comprueba que el ZIP/carpeta contiene todos los archivos requeridos.",
        "log_built_file": "[OK] Generado: {path}",
        "log_done": "\n¡Proceso completado con éxito!",
        "done_title": "Cartucho(s) listo(s)",
        "done_msg": "Compilación completada.\n\nArchivos guardados en:\n{files}",
        "log_error": "[ERROR] {err}",
        "err_title": "Error",
        "err_no_manual_script": "No se encontró manual/make_manual.py en el repositorio.",
        "warn_no_imgs": "[AVISO] No hay capturas .png en manual/img/. Si faltan imágenes, el PDF puede fallar hasta que añadas las capturas tomadas en un emulador.",
        "log_making_manual": "\n--- Generando manuales PDF (ES / EN) ---",
        "err_making_manual": "No se pudieron generar los PDFs del manual. Revisa el registro (por ejemplo, si faltan las capturas en manual/img/ o fuentes en el sistema).",
        "log_manual_ok": "[OK] Manuales generados en: {path}",
        "manual_done_title": "Manuales generados",
        "manual_done_msg": "Se han generado manual_es.pdf y manual_en.pdf en:\n{path}",
    },
    "en": {
        "window_title": "Rally-X / New Rally-X — GX4000 Builder",
        "lang_label": "Language / Idioma:",
        "asm_default": "(auto on build)",
        "f_asm": "1. sjasmplus assembler (auto-downloaded if missing)",
        "btn_browse_exe": "Browse .exe...",
        "f_roms": "2. Select extracted folder or MAME .zip (one or both)",
        "lbl_rx": "Rally-X:",
        "lbl_nrx": "New Rally-X:",
        "btn_dir": "Folder...",
        "btn_zip": ".ZIP...",
        "btn_build": "Auto-build (.CPR)",
        "btn_manual": "Generate PDF manual (ES/EN)",
        "f_log": "Automatic log",
        "dlg_pick_asm": "Select sjasmplus.exe",
        "ft_exe": "Executable",
        "ft_all": "All files",
        "dlg_pick_dir": "Select the folder containing the ROMs",
        "dlg_pick_zip": "Select the MAME romset .zip file",
        "ft_zip": "ZIP archive",
        "warn_missing_roms_title": "Missing input",
        "warn_missing_roms_msg": "Select at least the Rally-X or New Rally-X folder or .zip.",
        "log_repo_found": "[OK] Project source code found.",
        "log_repo_downloading": "[INFO] Downloading rally-x-gx4000 source code from GitHub...",
        "err_repo_download": "Could not download the repository from GitHub. Check your Internet connection.",
        "err_repo_no_build": "Repository was downloaded, but tools/build.py was not found.",
        "log_repo_ready": "[OK] Source code downloaded and ready.",
        "log_pkg_ok": "[OK] {pkg} available.",
        "log_pkg_installing": "[INFO] Installing {pkg} automatically...",
        "log_pkg_installed": "[OK] {pkg} installed.",
        "log_pkg_err": "[ERROR] Could not install {pkg}:\n{err}",
        "log_asm_found": "[OK] sjasmplus found at: {path}",
        "log_asm_downloading": "[INFO] Downloading latest Windows sjasmplus release from GitHub...",
        "err_asm_no_asset": "No binary sjasmplus package found in the latest release.",
        "log_asm_dl_file": "[INFO] Downloading {name}...",
        "err_asm_not_found": "sjasmplus was downloaded, but sjasmplus.exe was not found inside the archive.",
        "log_asm_ready": "[OK] sjasmplus ready at: {path}",
        "err_invalid_path": "Invalid path for {game}: {path}",
        "log_compiling": "\n--- Building {game} ---",
        "err_compiling": "Error building {game}. Check that the ZIP/folder contains all required files.",
        "log_built_file": "[OK] Generated: {path}",
        "log_done": "\nProcess completed successfully!",
        "done_title": "Cartridge(s) ready",
        "done_msg": "Build completed.\n\nFiles saved to:\n{files}",
        "log_error": "[ERROR] {err}",
        "err_title": "Error",
        "err_no_manual_script": "manual/make_manual.py was not found in the repository.",
        "warn_no_imgs": "[WARNING] No .png images in manual/img/. If images are missing, PDF generation may fail until you add emulator screenshots.",
        "log_making_manual": "\n--- Generating PDF manuals (ES / EN) ---",
        "err_making_manual": "Could not generate the PDF manuals. Check the log (for example, missing images in manual/img/ or system fonts).",
        "log_manual_ok": "[OK] Manuals generated in: {path}",
        "manual_done_title": "Manuals generated",
        "manual_done_msg": "manual_es.pdf and manual_en.pdf have been generated in:\n{path}",
    },
}


def load_saved_lang():
    try:
        if os.path.isfile(CONFIG_FILE):
            with open(CONFIG_FILE, "r", encoding="utf-8") as f:
                data = json.load(f)
            lang = data.get("lang")
            if lang in TEXTS:
                return lang
    except Exception:
        pass
    return "es"


def save_lang(lang):
    try:
        with open(CONFIG_FILE, "w", encoding="utf-8") as f:
            json.dump({"lang": lang}, f, indent=2)
    except Exception:
        pass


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
        self.lang = load_saved_lang()
        self.title(self._t("window_title"))
        self.geometry("630x555")
        self.resizable(False, False)

        detected_asm = find_local_sjasmplus()
        self._asm_is_default = detected_asm is None
        self.rx_path = tk.StringVar()
        self.nrx_path = tk.StringVar()
        self.asm_path = tk.StringVar(value=detected_asm or self._t("asm_default"))
        self.lang_var = tk.StringVar(value=LANG_LABELS[self.lang])

        self._build_ui()

    def _t(self, key, **kwargs):
        template = TEXTS.get(self.lang, TEXTS["es"]).get(key, TEXTS["es"].get(key, key))
        return template.format(**kwargs) if kwargs else template

    def _build_ui(self):
        pad = {"padx": 12, "pady": 5}

        top_bar = tk.Frame(self)
        top_bar.pack(fill="x", padx=12, pady=(10, 2))
        self.lbl_lang = tk.Label(top_bar, text=self._t("lang_label"))
        self.lbl_lang.pack(side="right", padx=(0, 6))
        self.lang_menu = tk.OptionMenu(
            top_bar,
            self.lang_var,
            *LANG_OPTIONS.keys(),
            command=self._on_lang_change,
        )
        self.lang_menu.pack(side="right")

        self.f_asm = tk.LabelFrame(self, text=self._t("f_asm"), padx=10, pady=8)
        self.f_asm.pack(fill="x", **pad)

        tk.Entry(self.f_asm, textvariable=self.asm_path, width=55).pack(side="left", padx=(0, 6))
        self.btn_browse_exe = tk.Button(self.f_asm, text=self._t("btn_browse_exe"), command=self._pick_asm)
        self.btn_browse_exe.pack(side="left")

        self.f_roms = tk.LabelFrame(self, text=self._t("f_roms"), padx=10, pady=8)
        self.f_roms.pack(fill="x", **pad)

        row1 = tk.Frame(self.f_roms)
        row1.pack(fill="x", pady=4)
        self.lbl_rx = tk.Label(row1, text=self._t("lbl_rx"), width=11, anchor="w")
        self.lbl_rx.pack(side="left")
        tk.Entry(row1, textvariable=self.rx_path, width=36).pack(side="left", padx=(0, 6))
        self.btn_rx_dir = tk.Button(row1, text=self._t("btn_dir"), command=lambda: self._pick_dir(self.rx_path))
        self.btn_rx_dir.pack(side="left", padx=2)
        self.btn_rx_zip = tk.Button(row1, text=self._t("btn_zip"), command=lambda: self._pick_zip(self.rx_path))
        self.btn_rx_zip.pack(side="left")

        row2 = tk.Frame(self.f_roms)
        row2.pack(fill="x", pady=4)
        self.lbl_nrx = tk.Label(row2, text=self._t("lbl_nrx"), width=11, anchor="w")
        self.lbl_nrx.pack(side="left")
        tk.Entry(row2, textvariable=self.nrx_path, width=36).pack(side="left", padx=(0, 6))
        self.btn_nrx_dir = tk.Button(row2, text=self._t("btn_dir"), command=lambda: self._pick_dir(self.nrx_path))
        self.btn_nrx_dir.pack(side="left", padx=2)
        self.btn_nrx_zip = tk.Button(row2, text=self._t("btn_zip"), command=lambda: self._pick_zip(self.nrx_path))
        self.btn_nrx_zip.pack(side="left")

        f_actions = tk.Frame(self)
        f_actions.pack(fill="x", padx=12, pady=6)

        self.btn_build = tk.Button(
            f_actions,
            text=self._t("btn_build"),
            font=("Segoe UI", 10, "bold"),
            bg="#1f6feb",
            fg="white",
            height=2,
            command=self._start_build,
        )
        self.btn_build.pack(side="left", fill="x", expand=True, padx=(0, 6))

        self.btn_manual = tk.Button(
            f_actions,
            text=self._t("btn_manual"),
            font=("Segoe UI", 9, "bold"),
            height=2,
            command=self._start_manual,
        )
        self.btn_manual.pack(side="left")

        self.f_log = tk.LabelFrame(self, text=self._t("f_log"), padx=8, pady=6)
        self.f_log.pack(fill="both", expand=True, **pad)

        self.log_box = scrolledtext.ScrolledText(self.f_log, height=10, state="disabled", font=("Consolas", 9))
        self.log_box.pack(fill="both", expand=True)

    def _on_lang_change(self, selected_label):
        new_lang = LANG_OPTIONS.get(selected_label, "es")
        if new_lang == self.lang:
            return

        old_default = TEXTS[self.lang]["asm_default"]
        self.lang = new_lang
        save_lang(new_lang)

        if self._asm_is_default or self.asm_path.get().strip() == old_default:
            self._asm_is_default = True
            self.asm_path.set(self._t("asm_default"))

        self._apply_language()

    def _apply_language(self):
        self.title(self._t("window_title"))
        self.lbl_lang.configure(text=self._t("lang_label"))
        self.f_asm.configure(text=self._t("f_asm"))
        self.btn_browse_exe.configure(text=self._t("btn_browse_exe"))
        self.f_roms.configure(text=self._t("f_roms"))
        self.lbl_rx.configure(text=self._t("lbl_rx"))
        self.btn_rx_dir.configure(text=self._t("btn_dir"))
        self.btn_rx_zip.configure(text=self._t("btn_zip"))
        self.lbl_nrx.configure(text=self._t("lbl_nrx"))
        self.btn_nrx_dir.configure(text=self._t("btn_dir"))
        self.btn_nrx_zip.configure(text=self._t("btn_zip"))
        self.btn_build.configure(text=self._t("btn_build"))
        self.btn_manual.configure(text=self._t("btn_manual"))
        self.f_log.configure(text=self._t("f_log"))

    def _log(self, text):
        self.after(0, self._append_log, text)

    def _append_log(self, text):
        self.log_box.configure(state="normal")
        self.log_box.insert("end", text + "\n")
        self.log_box.see("end")
        self.log_box.configure(state="disabled")

    def _set_buttons_enabled(self, enabled):
        state = "normal" if enabled else "disabled"
        self.btn_build.configure(state=state)
        self.btn_manual.configure(state=state)
        self.lang_menu.configure(state=state)

    def _pick_asm(self):
        p = filedialog.askopenfilename(
            title=self._t("dlg_pick_asm"),
            filetypes=[(self._t("ft_exe"), "*.exe"), (self._t("ft_all"), "*.*")],
        )
        if p:
            self._asm_is_default = False
            self.asm_path.set(p)

    def _pick_dir(self, var):
        p = filedialog.askdirectory(title=self._t("dlg_pick_dir"))
        if p:
            var.set(p)

    def _pick_zip(self, var):
        p = filedialog.askopenfilename(
            title=self._t("dlg_pick_zip"),
            filetypes=[(self._t("ft_zip"), "*.zip")],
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
            self._log(self._t("log_repo_found"))
            return

        self._log(self._t("log_repo_downloading"))
        blob = None
        for url in REPO_ZIP_URLS:
            try:
                blob = self._download_bytes(url)
                break
            except Exception:
                continue

        if not blob:
            raise RuntimeError(self._t("err_repo_download"))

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
            raise RuntimeError(self._t("err_repo_no_build"))

        self._log(self._t("log_repo_ready"))

    def _ensure_package(self, import_name, pip_name):
        try:
            __import__(import_name)
            self._log(self._t("log_pkg_ok", pkg=pip_name))
            return True
        except ImportError:
            self._log(self._t("log_pkg_installing", pkg=pip_name))
            res = subprocess.run(
                [sys.executable, "-m", "pip", "install", pip_name],
                capture_output=True,
                text=True,
            )
            if res.returncode == 0:
                self._log(self._t("log_pkg_installed", pkg=pip_name))
                return True
            self._log(self._t("log_pkg_err", pkg=pip_name, err=res.stderr))
            return False

    def _set_detected_asm(self, path):
        self._asm_is_default = False
        self.asm_path.set(path)

    def _ensure_sjasmplus(self):
        cur = self.asm_path.get().strip()
        if cur and not self._asm_is_default and os.path.isfile(cur):
            return cur

        local = find_local_sjasmplus()
        if local:
            self.after(0, self._set_detected_asm, local)
            self._log(self._t("log_asm_found", path=local))
            return local

        self._log(self._t("log_asm_downloading"))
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
            raise RuntimeError(self._t("err_asm_no_asset"))

        os.makedirs(AUTO_ASM_DIR, exist_ok=True)
        asset_name = win_asset["name"]
        dl_url = win_asset["browser_download_url"]
        self._log(self._t("log_asm_dl_file", name=asset_name))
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
            raise RuntimeError(self._t("err_asm_not_found"))

        self.after(0, self._set_detected_asm, target_exe)
        self._log(self._t("log_asm_ready", path=target_exe))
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
        raise RuntimeError(self._t("err_invalid_path", game=game, path=path))

    def _start_build(self):
        rx = self.rx_path.get().strip()
        nrx = self.nrx_path.get().strip()

        if not rx and not nrx:
            messagebox.showwarning(
                self._t("warn_missing_roms_title"),
                self._t("warn_missing_roms_msg"),
            )
            return

        self._set_buttons_enabled(False)
        threading.Thread(target=self._run_worker, args=(rx, nrx), daemon=True).start()

    def _run_worker(self, rx, nrx):
        try:
            self._ensure_repo_sources()

            if not self._ensure_package("PIL", "pillow"):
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
                    self._log(self._t("log_compiling", game=game))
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
                        raise RuntimeError(self._t("err_compiling", game=game))

                    cpr_src = os.path.join(BUILD_DIR, f"{game}_gx4000.cpr")
                    cpr_dst = os.path.join(OUT_DIR, f"{game}_gx4000.cpr")
                    shutil.copy2(cpr_src, cpr_dst)
                    built_files.append(cpr_dst)
                    self._log(self._t("log_built_file", path=cpr_dst))

            self._log(self._t("log_done"))
            if sys.platform.startswith("win"):
                os.startfile(OUT_DIR)
            msg = self._t("done_msg", files="\n".join(built_files))
            title = self._t("done_title")
            self.after(0, lambda m=msg, t=title: messagebox.showinfo(t, m))
        except Exception as exc:
            self._log(self._t("log_error", err=exc))
            err_msg = str(exc)
            err_title = self._t("err_title")
            self.after(0, lambda e=err_msg, t=err_title: messagebox.showerror(t, e))
        finally:
            self.after(0, lambda: self._set_buttons_enabled(True))

    def _start_manual(self):
        self._set_buttons_enabled(False)
        threading.Thread(target=self._run_manual_worker, daemon=True).start()

    def _run_manual_worker(self):
        try:
            self._ensure_repo_sources()

            if not self._ensure_package("PIL", "pillow"):
                return
            if not self._ensure_package("reportlab", "reportlab"):
                return

            if not os.path.isfile(MANUAL_SCRIPT):
                raise RuntimeError(self._t("err_no_manual_script"))

            if not os.path.isdir(MANUAL_IMG_DIR) or not any(
                f.lower().endswith(".png") for f in os.listdir(MANUAL_IMG_DIR)
            ):
                self._log(self._t("warn_no_imgs"))

            self._log(self._t("log_making_manual"))
            proc = subprocess.run(
                [sys.executable, MANUAL_SCRIPT],
                cwd=os.path.join(ROOT, "manual"),
                capture_output=True,
                text=True,
            )
            if proc.stdout.strip():
                self._log(proc.stdout.strip())
            if proc.returncode != 0:
                if proc.stderr.strip():
                    self._log(proc.stderr.strip())
                raise RuntimeError(self._t("err_making_manual"))

            manual_dir = os.path.join(ROOT, "manual")
            self._log(self._t("log_manual_ok", path=manual_dir))
            if sys.platform.startswith("win"):
                os.startfile(manual_dir)
            msg = self._t("manual_done_msg", path=manual_dir)
            title = self._t("manual_done_title")
            self.after(0, lambda m=msg, t=title: messagebox.showinfo(t, m))
        except Exception as exc:
            self._log(self._t("log_error", err=exc))
            err_msg = str(exc)
            err_title = self._t("err_title")
            self.after(0, lambda e=err_msg, t=err_title: messagebox.showerror(t, e))
        finally:
            self.after(0, lambda: self._set_buttons_enabled(True))


if __name__ == "__main__":
    app = RallyXBuilderApp()
    app.mainloop()
