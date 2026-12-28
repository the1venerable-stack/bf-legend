# BF Legend Ultra v13.0 — Codex Turbo & Delta Edition

## الملفات
- `BFLegend_Ultra_v13_Codex_Delta.lua`: النسخة الكاملة بلغة **Luau** (ملف واحد).
- `loadstring_local.lua`: مشغّل محلي داخل مجلد `Workspace`.

## أبرز إصلاحات v13.0
### 1. إصلاح وضع `فاكهة كلك` (`M1` مثل `LIGHT` و`Kitsune`)
- **رفع المسافة لوضع آمن:** تم رفع التثبيت إلى `(0, clamp(farmHeight, 13, 18), 2)` بدلاً من `7` ستاد، لمنع الأعداء من ضرب اللاعب أثناء الهجوم.
- **مراقب هبوط الدم التلقائي (`Auto-Probe`):**
  1. يفعّل `RE/RegisterAttack` + `RE/RegisterHit` (باستخدام `Head` أولاً).
  2. يرسل `LeftClickRemote:FireServer(dir, combo)` مع تدوير الكومبو `1..4`.
  3. يفعّل `tool:Activate()` و`firesignal(tool.Activated)`.
  4. إذا لم ينقص دم الهدف خلال **`0.45s`** يشغّل تلقائياً لمس/نقر حقيقي (`VirtualInputManager:SendMouseButtonEvent` + `VirtualUser:ClickButton1`) على موقع الهدف الآمن في الشاشة.
- **زر تشخيص ونسخ (`فحص سلاح الفاكهة كلك (M1) الآن`):** يعرض اسم الفاكهة و`ToolTip` وكل الريموتات داخل الأداة ووضع الضرب الفعلي (`LCR+RH`/`LCR+TAP`/`RH+TAP`) و`ΔHP` وينسخ التقرير للحافظة.

### 2. محرك هدايا الكاندي للبحر الأول والثاني والثالث (مطابق للصور)
- يرصد الصناديق الملوّنة الحقيقية ذات اللمعان/النجوم فقط (البنفسجي، الأزرق، الأحمر، الأبيض) ويتجاهل الديكور والحاويات المجمّعة والمجسمات الكبيرة (`> 22` ستاد).
- يتعرّف مباشرة على **بوتات الهدايا الفعلية** في `Enemies`: `Present Thief`، `Boxed Snowman`، `Evil Elf`، `Present Goon`، `Runaway Elf` (إضافة إلى `Elf`/`Krampus`/`Grinch`).
- يفحص **`CollectionService`** + **`_WorldOrigin`** + المجلدات المباشرة + ماسحاً خلفياً متدرّجاً حتى **`90,000` عنصر** (مع `task.wait()` كل `300` عنصر — بدون تعليق على الجوال).
- **تنقّل ذكي بين الجزر (`DB.GiftPatrol`):** يدعم **البحر 1 و2 و3** (`Kingdom of Rose`، `North Pole`، `Green Zone`، `Port Town`، `Sea of Treats`، `Cake/Chocolate/Ice Cream/Peanut`، `Hydra`، `Great Tree`، `Floating Turtle`، `Haunted Castle`، `Tiki Outpost`، إلخ) لتفعيل `StreamingEnabled` وإيجاد الهدايا.
- يكسر الهدية عن قرب (`(0, 3.5, 2)`) ويثبّت الموقع لقتل كل البوتات (`190` ستاد + مهلة `2.5s`) قبل الانتقال للهدية التالية.
- **زر تشخيص ونسخ (`فحص الهدايا/الكاندي حولي + نسخ التقرير`):** يعرض عدد الهدايا والبوتات والكاندي وأسماء أقرب العناصر اللامعة وينسخها للحافظة.

## الإعدادات والتشغيل
- حفظ الإعدادات: `BFLegendUltra/config_v13.json` (والبديل `BFLegend_Config_v13.json`).
- رابط التشغيل المباشر:
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/the1venerable-stack/bf-legend/main/main.lua"))()
```
