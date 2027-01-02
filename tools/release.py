"""Builds a version for Windows and Mac into build/release. Run: python tools/release.py 1.0.1
Everything in that folder belongs into the GitHub release v1.0.1: the zips for new players, the .pck files and
surum.json for the updater inside the game (scripts/net/updater.gd)."""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
OUT = BUILD / "release"
ENGINE = os.environ.get("GODOT") or str(next(Path(os.environ["LOCALAPPDATA"], "Microsoft/WinGet/Packages").glob("GodotEngine*/Godot_v*_console.exe")))

PLAY = """3. Birlikte oynamak için herkes aynı Wi-Fi'da olsun.
   Bir kişi menüden "Oyun kur"a girip oyunu başlatır.
   Diğerleri "Oyuna katıl" sayfasındaki listeden katılır.
   Windows ve Mac birlikte oynayabilir.
   Herkes gelene kadar ısınma sürer; oyunu kuran ENTER'a basınca maç başlar.
   Liste boş kalırsa oyunu kuranın ekranındaki adresi yazıp "Katıl"a bas.

Oyun her açılışta yeni sürüme bakar, varsa kendisi indirip yeniden açılır.
İnternet yoksa olduğu gibi çalışır.

Bağlantı koparsa oyun 25 saniye boyunca kendisi geri girmeyi dener.

Tuşlar: WASD, Space, Shift koşma, sol/sağ tık saldırı, C Q E yetenek,
X ulti, F savuşturma, V silahı incele, B karakter değiştir, Tab skor, H yeteneklerin, Esc menü.
Antrenmanda ve F1 geliştirici modunda: F2 serbest kamera; antrenmanda ayrıca
F3 botları dondurur, F4 botları siler ya da geri getirir.
Oyunu kuran F5 ile yönetim sayfasını açar: oyuncu atar, yasaklar, eşeğe çevirir.
Karakter laflarının sesi Esc menüsünden kısılır ya da kapatılır.
Oyun takılırsa Ayarlar > Görüntü'den kaliteyi ya da çözünürlüğü düşür.
Hâlâ takılırsa aynı sayfadaki "Performans raporunu kopyala"ya bas ve oyunu
geliştirene gönder. Raporda oyuncu adı ve IP yoktur.
F10, FPS'i ve oyunu neyin yavaşlattığını gösterir. MacBook'ta oyun 30 FPS'te
kalıyorsa Düşük Güç Modu'nu kapat ya da aynı yerden VSync'i kapat.
Sarsıntı Esc menüsünden kısılır.
"""
WINDOWS = """BIÇAK ARENA (Windows)

1. Bu klasörü zip'ten çıkar. İki BicakArena dosyası yan yana kalsın.
2. "BicakArena.exe" dosyasına çift tıkla.
   Windows uyarı gösterirse: Ek bilgi > Yine de çalıştır.
   Oyunu kuran, Windows güvenlik duvarı sorusunda "İzin ver" demeli.
""" + PLAY + """
Oyun kapanır ya da atarsa: "Kayitlar.cmd" dosyasını aç, en yeni
godot.log dosyasını oyunu geliştirene gönder.
"""
MAC = """BIÇAK ARENA (Mac)

1. Zip'e çift tıkla. İçinden çıkan "Bicak Arena" uygulamasını
   "Uygulamalar" klasörüne sürükle (klasörü ya da zip'i değil,
   yalnızca uygulamayı). Bu yazı dosyası gerekmez, silebilirsin.
2. Uygulamayı aç. Mac "açılamadı" ya da "doğrulanamadı" derse:
   Sistem Ayarları > Gizlilik ve Güvenlik, en altta "Yine de Aç".
   Bu yalnızca ilk seferde gerekir.
   "Yerel ağdaki aygıtları bulma" sorusuna "İzin ver" de,
   yoksa arkadaşlarının oyununu göremezsin.
""" + PLAY + """
Oyun kapanır ya da atarsa Finder'da Git > Klasöre Git:
~/Library/Application Support/Godot/app_userdata/Bicak Arena/logs
"""
LOGS = '@echo off\r\nexplorer "%APPDATA%\\Godot\\app_userdata\\Bicak Arena\\logs"\r\n'


def set_version(version: str) -> None:
    for file, pattern in ((ROOT / "project.godot", r'(config/version=")[^"]*'), (ROOT / "export_presets.cfg", r'(application/(?:short_)?version=")[^"]*')):
        text = file.read_text(encoding="utf-8")
        text, count = re.subn(pattern, rf"\g<1>{version}", text)
        assert count, file
        file.write_text(text, encoding="utf-8", newline="\n")


def godot(*arguments: str) -> None:
    done = subprocess.run([ENGINE, "--headless", "--path", str(ROOT), *arguments], capture_output=True, text=True, encoding="utf-8", errors="replace")
    errors = [line for line in (done.stdout + done.stderr).splitlines() if "ERROR" in line]
    if done.returncode or errors:
        sys.exit("\n".join(errors) or f"Godot ended with {done.returncode}")


def check(pack: Path, version: str) -> None:
    data = pack.read_bytes()
    at = data.find(b"application/config/version")
    if version.encode() not in data[at:at + 64]:
        sys.exit(f"{pack.name} is not version {version}; do not build two versions at the same time")
    for word in (b"C:/Users/", b"C:\\Users\\", b"res://tests/", b"res://tools/"):
        if word in data:
            sys.exit(f"{pack.name} contains {word!r}")


def main() -> None:
    version = sys.argv[1]
    assert re.fullmatch(r"\d+\.\d+\.\d+", version), "version like 1.2.3"
    set_version(version)
    shutil.rmtree(BUILD, ignore_errors=True)
    OUT.mkdir(parents=True)
    (BUILD / ".gdignore").touch()
    (BUILD / "windows").mkdir()
    (BUILD / "mac").mkdir()
    # An override of this computer must not travel along.
    override = ROOT / "override.cfg"
    assert not override.exists() or "override.cfg" in (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    subprocess.run([sys.executable, str(ROOT / "tools/load_order.py")], check=True)
    godot("--import")
    godot("--export-release", "Windows")
    godot("--export-release", "Mac")

    windows_pack = OUT / "oyun-windows.pck"
    mac_pack = OUT / "oyun-mac.pck"
    shutil.copy(BUILD / "windows/BicakArena.pck", windows_pack)
    mac_zip = OUT / "BicakArena-Mac.zip"
    shutil.copy(BUILD / "mac/BicakArena-Mac.zip", mac_zip)
    with zipfile.ZipFile(mac_zip, "a", zipfile.ZIP_DEFLATED) as pack:
        name = next(name for name in pack.namelist() if name.endswith(".pck"))
        mac_pack.write_bytes(pack.read(name))
        pack.writestr("OKU.txt", MAC.encode("utf-8"))
    with zipfile.ZipFile(OUT / "BicakArena-Windows.zip", "w", zipfile.ZIP_DEFLATED) as pack:
        for name in ("BicakArena.exe", "BicakArena.pck"):
            pack.write(BUILD / "windows" / name, f"BicakArena/{name}")
        pack.writestr("BicakArena/Kayitlar.cmd", LOGS)
        pack.writestr("BicakArena/OKU.txt", WINDOWS.encode("utf-8-sig"))
    # Usually both systems get the same data: then one file is enough for both.
    if mac_pack.read_bytes() == windows_pack.read_bytes():
        mac_pack.unlink()
        mac_pack = windows_pack = windows_pack.rename(OUT / "oyun.pck")
    packs = {}
    for name, pack in (("windows", windows_pack), ("mac", mac_pack)):
        check(pack, version)
        packs[name] = {"file": pack.name, "size": pack.stat().st_size, "sha256": hashlib.sha256(pack.read_bytes()).hexdigest()}
    engine = subprocess.run([ENGINE, "--version"], capture_output=True, text=True).stdout.split(".stable")[0]
    engine += ".0" * (2 - engine.count("."))
    (OUT / "surum.json").write_text(json.dumps({"version": version, "engine": engine, "packs": packs}, indent=1), encoding="utf-8")
    for file in sorted(OUT.iterdir()):
        print(f"{file.name}: {file.stat().st_size / 1e6:.1f} MB")


main()
