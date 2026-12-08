# Gizemli Ada

Renkli, stilize ve düşük poligonlu bir 3D ada keşif prototipi. Godot 4.7.2 ve
GDScript ile geliştirilmiştir; tüm dünya, karakter ve arayüz çalışma anında
kodla üretilir. Harici model, doku veya ücretli eklenti kullanılmaz.

> **Amaç:** GT 710 sınıfı eski bir ekran kartında akıcı çalışan, ilk oynanabilir
> dikey dilim. Keşif, toplanabilir eşya, basit görev, HUD ve bölge bazlı
> yüklemeye uygun bir dünya mimarisi.

## Çalıştırma

1. Godot 4.7.2 kurulu olmalı.
2. Proje klasörünü Godot'da aç (`C:\Games\GizemliAda`).
3. `F5` ile çalıştır veya terminalde:

```powershell
godot --path C:\Games\GizemliAda
```

İlk açılışta görev kartı, sayaç ve “Keşfe Başla” ekranı görünür. Oyun bu ekran
kapanana kadar duraklatılmıştır ve fare serbesttir.

## Kontroller

| Tuş | İşlev |
| --- | --- |
| `W A S D` | Hareket |
| `Shift` | Koşma |
| `Space` | Zıplama |
| `Fare` | Kamerayı döndürme |
| `E` | Yakındaki nesneyle etkileşim |
| `ESC` | fareyi bırak / ara ver, tekrar `ESC` ile devam et |

## Oynanış

- Başlangıç görevi **“Kayıp Parçalar”**: adaya savrulmuş **6 Ay Taşı**nı bul.
- Ay Taşları kristal hâlinde parlar; yaklaşınca ekranın altında `E` istemi çıkar.
- Her taş sayacı ve görev çubuğunu günceller.
- Altıncı taş toplandığında görev tamamlanır ve antik sunağın üzerinde
  altın renkli bir ışık sütunu yükselir.
- Kalıntılardaki taş tablet okunabilir; adanın hikâyesini anlatır.
- Denize düşen oyuncu otomatik olarak başlangıç noktasına döner.
- Göl sığdır; içinde yürünebilir.

## Dünya içeriği

- Prosedürel yükseklik fonksiyonuyla üretilmiş çimenli tepeler, kaya yamaçlar,
  kumsal ve deniz.
- Yaklaşık 1.100 MultiMesh örneği: geniş yapraklı ağaçlar, çamlar, palmiyeler,
  kayalar, çalılar, çim tutamları ve çiçekler.
- Göl, göl yüzeyi, şelale kayası, üst havuz, şelale perdeleri, köpük ve serpinti.
- Antik taş kalıntıları: kırık sütunlar, kemer, rune halkaları, sunak, tablet,
  devrilmiş sütunlar ve enkaz.
- Ufukta düşük poligonlu dağ silsilesi, prosedürel gökyüzü, güneş ve atmosferik
  sis.
- Tamamen kodla üretilmiş düşük poligonlu kâşif karakteri ve yürüme animasyonu.

## Proje yapısı

```text
GizemliAda/
├─ project.godot
├─ README.md
├─ assets/
│  ├─ icon.svg
│  └─ shaders/
│     ├─ water.gdshader
│     ├─ waterfall.gdshader
│     └─ quest_beam.gdshader
├─ scenes/
│  ├─ main.tscn
│  ├─ interactables/
│  │  ├─ collectible.tscn
│  │  └─ lore_tablet.tscn
│  ├─ player/
│  │  └─ player.tscn
│  └─ world/
│     └─ island.tscn
├─ scripts/
│  ├─ globals/
│  │  ├─ game_input.gd
│  │  └─ game_state.gd
│  ├─ interactables/
│  │  ├─ collectible.gd
│  │  └─ lore_tablet.gd
│  ├─ main.gd
│  ├─ player/
│  │  ├─ camera_rig.gd
│  │  ├─ player.gd
│  │  └─ player_model.gd
│  ├─ ui/
│  │  └─ hud.gd
│  └─ world/
│     ├─ island.gd
│     ├─ mesh_factory.gd
│     ├─ prop_scatterer.gd
│     ├─ region.gd
│     ├─ region_manager.gd
│     ├─ ruins_builder.gd
│     ├─ terrain_generator.gd
│     └─ water_features.gd
├─ ui/
│  └─ hud.tscn
└─ tools/            # yalnızca geliştirme/doğrulama araçları
   ├─ capture.gd / capture.tscn
   └─ validate.gd / validate.tscn
```

## Teknik mimari

### Arazi

`TerrainGenerator.height_at(x, z)` tek doğruluk kaynağıdır. Hem arazi mesh'i hem
de ağaç, kaya, çim ve toplanabilir yerleşimi aynı fonksiyonu kullanır. Ada dört
çeyrek parçaya bölünür (`NW`, `NE`, `SW`, `SE`) ve her parça ayrı bir
`WorldRegion` düğümü altında oluşturulur.

`height_at` içinde göl çukuru, şelale kayası, kalıntı platformu ve başlangıç
açıklığı yumuşak geçişlerle düzleştirilir. Yol renkleri `path_factor` ile
arazi vertex renklerine karıştırılır.

### Bölge yönetimi

`RegionManager`, oyuncunun her bölgenin merkezine uzaklığını denetler ve
`WorldRegion.update_streaming()` üzerinden bölge görünürlüğünü yönetir. Prototipte
eşikler yüksektir; tüm ada görünür kalır. İleride bölge başına `PackedScene`
yükleme/boşaltma, çarpışma ve MultiMesh üretimini bu sınıfa taşımak için hazır
bir sınırdır.

### Çizim çağrılarını azaltma

Tekrarlanan çevre nesneleri `MultiMeshInstance3D` ile çizilir. Her nesne türü ve
bölge için tek çizim çağrısı oluşur. Çim ve çiçekler gölge üretmez; ağaç, kaya ve
çalılar gölge üretir. `visibility_range_end` ile küçük bitkiler uzakta kesilir.
Arazi parçaları yalnızca dört mesh ve dört trimesh çarpışma şeklidir.

### Kamera ve oyuncu

`PlayerController` bir `CharacterBody3D`'dir: ivmeli hareket, koşma, zıplama
tamponu/coyote time, model dönüşü ve `E` etkileşimi içerir. `ThirdPersonCamera`
fare yaw/pitch değerlerini yönetir ve pivot ile kamera arasında ışın testi
yaparak kameranın duvarların/ağaçların arkasına geçmesini engeller. Engele
girildiğinde kamera anında içeri çekilir, engel kalkınca yumuşakça açılır.

### Oyun durumu ve arayüz

`GameState` autoload'u toplanan taş sayısını, görev hedefini, fare/oyun
durumunu ve tüm UI sinyallerini taşır:

- `shard_total_changed(collected, total)`
- `quest_changed(title, description, progress, goal, completed)`
- `notification(text)`
- `prompt_changed(text)`
- `game_started`

`HUD` (CanvasLayer) tamamen kodla kurulur: görev kartı, ilerleme çubuğu, taş
sayacı, kontrol paneli, etkileşim istemi, bildirim balonu, başlangıç ekranı ve
duraklatma ekranı. Oyun başlangıçta duraklatılır; `Keşfe Başla` düğmesi fareyi
yakalar ve oyunu başlatır.

## Performans notları (GT 710)

- GL Compatibility renderer, MSAA kapalı.
- Yaklaşık 1.100 çevre örneği yalnızca ~37 MultiMesh çizim çağrısında.
- Çim/çiçek gölgeleri kapalı; gölge mesafesi 78 m ile sınırlı.
- Arazi 4 × 48 × 48 hücre; toplam yaklaşık 18 bin üçgen.
- Şelale serpintisi 22 parçacık, düşük çözünürlüklü prosedürel dokular.
- Bölge bazlı yükleme için mimari hazır; eşikler düşürülerek bellek/çizim
  yükü daha da azaltılabilir.

## Ayarlama noktaları

- Görev hedefi: `scripts/globals/game_state.gd` → `QUEST_GOAL`.
- Toplanabilir konumları: `scripts/world/island.gd` → `_make_collectible_spots()`.
- Arazi şekli ve simgeleri: `scripts/world/terrain_generator.gd`.
- Ağaç/kaya/çim yoğunluğu ve türleri: `scripts/world/prop_scatterer.gd`.
- Kalıntı yerleşimi: `scripts/world/ruins_builder.gd` ve `TerrainGenerator.RUIN_CENTER`.
- Bölge yükleme eşikleri: `WorldRegion.load_distance` / `unload_distance`.

## Geliştirme doğrulaması

Proje içinde iki yardımcı araç vardır:

```powershell
# Oynanış mantığını başsız modda sına (hareket, suya düşme, 6 taş, görev, ışık sütunu)
godot --headless --path C:\Games\GizemliAda res://tools/validate.tscn

# Altı farklı sahne görüntüsü al (başlangıç ekranı, spawn, kalıntılar, göl, genel bakış, Ay Taşı)
godot --path C:\Games\GizemliAda res://tools/capture.tscn
```

`validate.tscn` tüm kontroller geçerse `DOĞRULAMA: TÜM KONTROLLER GEÇTİ` yazar.
`capture.tscn` görüntüleri `user://screenshots` altına kaydeder; Windows'ta bu
genellikle `%APPDATA%\Godot\app_userdata\Gizemli Ada\screenshots` klasörüdür.

## Bilinen sınırlar / sonraki adımlar

- Savaş, envanter ve kayıt sistemi yoktur (kapsam dışı).
- Bölge yükleme şu an yalnızca görünürlük yönetimidir; gerçek sahne
  yükleme/boşaltma bir sonraki adımdır.
- Su etkileşimi basittir: denize düşünce yeniden doğma, gölde yürüme.
- Ses, müzik ve ayarlar menüsü henüz yoktur.
- Görev zinciri tek görevden oluşur.
