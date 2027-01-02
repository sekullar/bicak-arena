# Bıçak Arena

Godot 4.8 ile yapılmış, aynı ağda en fazla 12 kişilik birinci şahıs bıçak arenası. Dokuz karakter, dört harita; Windows ve Mac birlikte oynayabilir.

## İndir

[Son sürüm](https://github.com/sekullar/bicak-arena/releases/latest)

- **Windows:** `BicakArena-Windows.zip` dosyasını çıkar, `BicakArena.exe` dosyasını aç. Uyarı çıkarsa: Ek bilgi > Yine de çalıştır.
- **Mac:** `BicakArena-Mac.zip` dosyasına çift tıkla. İçinden çıkan klasörde `Bicak Arena` uygulamasını (klasörün kendisini değil) Uygulamalar klasörüne sürükle. İlk açılışta engellenirse: Sistem Ayarları > Gizlilik ve Güvenlik > Yine de Aç.

Oyun her açılışta yeni sürüme bakar, varsa kendisi indirip yeniden açılır.

## Geliştirme

- Çalıştırma: Godot 4.8 ile `scenes/main.tscn`.
- Testler: `godot --headless --path . res://tests/test_combat.tscn` (`tests/` altındaki her `test_*.tscn`).
- Açılış: `scenes/start.tscn` yükleme çubuğunu gösterir (`scripts/passage.gd`). Yeni script eklenince `python tools/load_order.py` yükleme sırasını yeniler; `release.py` bunu kendisi de yapar.
- İkon: `python tools/make_icon.py`. Yükleme ekranı değişirse motorun ilk resmi `art/preview/start_shot.tscn` ile yeniden çekilir.
- Yeni sürüm: `python tools/release.py 1.0.1`, sonra `build/release` içindekiler `v1.0.1` sürümüne eklenir.

Seslerin kaynakları ve kullanım şartları: `audio/CREDITS.txt`.
