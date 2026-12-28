# BF Legend Ultra v12.0 — Codex Turbo & Delta Edition

## الملفات
- `BFLegend_Ultra_v12_Codex_Delta.lua`: النسخة الكاملة المحدّثة بلغة **Luau** (ملف واحد).
- `loadstring_local.lua`: مشغّل محلي عند وضع الملف داخل مجلد `Workspace`.

## أبرز إصلاحات v12.0
### 1. جمع الكاندي والهدايا الشغّالة (Zero-Freeze)
- إلغاء المسح المتزامن الثقيل (`45,000` عنصر كل `0.02s`) الذي كان يسبّب تعليق الهاتف في **v11.0**.
- **مسح فوري خفيف** للمجلدات المباشرة (`Enemies`، `ObtainableCandy`، `Candy`، `CandyDrops`، `PresentSpawnLocations`، `PresentDrop`، `Presents`، `Gifts`، `GiftBoxes`، `North Pole`، `Christmas Island`) مع كاش `0.25s`.
- **ماسح خلفي متدرّج** يعمل مرة كل `3.5s` كحد أقصى ويريح الخيط الرئيسي (`task.wait()`) كل `250` عنصر، بدون أي هبوط فريمات.
- يقتصر الاستهداف على الهدايا الشغّالة فقط (`Humanoid` حي، أو لمعان/إضاءة/مؤثرات مثل `Highlight`/`SelectionBox`/`Trail`/`ParticleEmitter`/`Sparkles`/`PointLight`، أو `ProximityPrompt`/`ClickDetector`/`TouchTransmitter`)، مع استبعاد الديكور والحاويات المجمّعة.
- عند ظهور بوتات (`1` أو `2` أو `3+`) حول الهدية يثبّت الموقع ويقتلها كلها (`175` ستاد) مع مهلة انتظار `2.0s` قبل الانتقال للهدية التالية.
- تحديث `espGifts` ليعتمد على الكاش الخلفي بدلاً من `Map:GetDescendants()`.

### 2. إصلاح جذري لوضع `فاكهة كلك` (`M1` مثل Light و Kitsune وغيرها)
- دالة `Combat.isFruit()` تتعرّف على الفواكه سواء عبر `WeaponType`/`ToolTip` أو وجود `LeftClickRemote` أو اسم الفاكهة.
- دالة `Combat.fruitClick()` تشغّل الطبقات الثلاث معاً حسب الفاكهة:
  1. `LeftClickRemote:FireServer(dir, combo)` مع تدوير الكومبو `1..4` واتجاه ثلاثي الأبعاد مباشر نحو الهدف.
  2. `RE/RegisterAttack` + `RE/RegisterHit` للفواكه ذات ضربات الـ blade/melee (مثل Light و Ice و Buddha).
  3. `tool:Activate()` مع بديل نقر خفيف (`>= 0.25s`) فقط عند غياب الريموتين لمنع تعطيل اللمس على الجوال.
- تعديل زاوية وارتفاع التثبيت (`Combat.offset("فاكهة كلك")`) إلى `(0, min(farmHeight, 7), 4)` لكي تصيب ضربات الفاكهة الهدف مباشرة بدلاً من الدوران أفقياً فوقه.
- أزرار تشخيص فوري داخل تبويب **التلفيل** (`فحص سلاح الفاكهة كلك (M1) الآن`) وتبويب **الأحداث** (`فحص الهدايا/الكاندي حولي الآن`).

## الإعدادات والتشغيل
- ملف الإعدادات: `BFLegendUltra/config_v12.json` (والبديل `BFLegend_Config_v12.json`).
- رابط التشغيل المباشر:
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/the1venerable-stack/bf-legend/main/main.lua"))()
```
