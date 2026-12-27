# M3 You — Garmin Connect IQ Watch Face

![M3 You Hero Banner](store_assets/hero_1440x720.png)

一款專為 Garmin AMOLED 圓形錶款打造的 **Material 3 Expressive** 風格錶面，結合 Google Sans Flex 圓潤氣泡雙層重疊時間、柔霧高對比幾何形狀、**14 套精心調校主題配色**、**5 個可自由替換的資料欄位槽位**、**8 種節日彩蛋**，以及專為 AMOLED 防烙印設計的 **空心細線 AOD 模式**。

---

## 核心特色

- **14 套 Material 3 主題配色（`#1`–`#14`）**：
  - 包含經典薰衣草紫、薄荷青檸綠、暖奶油珊瑚橘、櫻花粉丁香紫、薰衣草薄荷、矢車菊藍珊瑚橘、奶油黃薄荷綠、萊姆黃綠長春花紫、冰霧藍、焦糖蜜桃、冷石墨灰、暖卵石灰、非常莓好、紫羅蘭金。
- **5 個可替換資料欄位槽位（雙端即時同步）**：
  - 支援 **手機 Connect IQ App** 與 **手錶原生 `Menu2` 設定選單** 單一資料源同步，並妥善協調手錶 `WatchFaceConfig` 樣式切換，不再互相覆蓋。
  - **分機型硬體自動適配**：具備氣壓計的 `Venu 3` 與 `Forerunner 265` 納入 **爬樓層數** 選項；`vivoactive 6` 則於手機與手錶端選單皆自動隱藏不支援的爬樓層欄位。
- **8 種節日限定彩蛋**：依公曆／農曆自動於小時數字右上角呈現應景小圖飾（聖誕節、元旦、萬聖節、復活節、農曆春節、端午節、中秋節、雙十節），可於設定自由開關，AOD 模式自動隱藏。


---

## 視覺預覽

### 13 套主題配色總覽（vivoactive 6 · 390×390）

![13 Themes Overview](docs/previews/themes_overview.png)

### 自訂資料欄位與專屬 AOD 實機畫面（Venu 3 · 454×454）

| #4 櫻花粉丁香紫（晴夜彎月＋Venu 3 爬樓層） | #6 矢車菊藍珊瑚橘（自訂天氣／雙時區／壓力） | #9 冰霧藍（對角雙色純黑溝＋壓力） | 專屬 AOD（空心細線防烙印） |
| :---: | :---: | :---: | :---: |
| ![Theme 4 Sakura Night](store_assets/screenshot_04_theme3_sakura_lilac.png) | ![Theme 6 Cornflower Coral](store_assets/screenshot_06_theme5_cornflower_coral.png) | ![Theme 9 Frost Blue](store_assets/screenshot_09_theme8_frost_blue.png) | ![AOD Wireframe](store_assets/screenshot_10_aod_wireframe.png) |

### 11 種單色幾何日夜天氣圖示（亮屏 vs AOD）

![Weather Icons Overview](docs/previews/weather_icons_overview.png)

---

## 14 套固定主題清單（`#1`–`#14`）

| 編號 | 英文名稱 | 正體中文名稱 | 視覺風格 |
| :-: | --- | --- | --- |
| `1` | Lavender Mono | 薰衣草紫 | 柔霧紫單色層次、霧藍灰天氣膠囊 |
| `2` | Mint Lime | 薄荷青檸綠 | 清新薄荷綠＋萊姆亮綠 |
| `3` | Warm Cream Coral | 暖奶油珊瑚橘 | 暖奶油米黃＋珊瑚粉橘 |
| `4` | Sakura Lilac | 櫻花粉丁香紫 | 櫻花粉紅＋丁香紫 |
| `5` | Lavender Mint | 薰衣草薄荷 | 柔紫小時＋薄荷綠分鐘（招牌配色） |
| `6` | Cornflower Coral | 矢車菊藍珊瑚橘 | 矢車菊藍＋珊瑚橘高對比 |
| `7` | Butter Mint | 奶油黃薄荷綠 | 奶油黃＋薄荷綠清新撞色 |
| `8` | Lime Periwinkle | 萊姆黃綠長春花紫 | 萊姆黃綠＋長春花藍紫 |
| `9` | Frost Blue | 冰霧藍 | 對角冰藍／霧海藍交錯＋純黑溝重疊 |
| `10` | Caramel Peach | 焦糖蜜桃 | 對角暖陶土蜜桃／焦糖棕＋純黑溝重疊、烤焦糖深咖心率形狀、燕麥拿鐵天氣膠囊與深焙咖啡步數底 |
| `11` | Cool Graphite | 冷石墨灰 | 上下雙色冷藍灰／銀灰小時與分鐘＋純黑溝重疊 |
| `12` | Warm Stone | 暖卵石灰 | 上下雙色暖灰褐／卵石色小時與分鐘＋純黑溝重疊 |
| `13` | Berry Berry Berry Good | 非常莓好 | 藍莓霧紫藍小時 × 草莓紅粉分鐘 × 覆盆莓玫瑰紫紅點綴，右側三形狀一形狀一莓果高對比配色 |
| `14` | Violet Gold | 紫羅蘭金 | 靈感源自湖人經典紫金配色（Forum Purple × Championship Gold），飽滿鮮亮紫羅蘭小時 × 冠軍金黃分鐘 × 紫金高對比三形狀 |

---

## 5 個可替換資料欄位槽位

### A 類：2 個進度條槽位（僅限具比例進度之指標）
- **`SlotTopArc`**（右上弧形進度條，預設：電量）
- **`SlotBottomWave`**（底部弧形波紋進度條，預設：步數）

可選資料：電量、步數、身體能量、壓力、每週熱血時間、降雨機率、相對濕度、紫外線指數（UV）、久坐提示條、今日卡路里（可自訂 `CalorieGoal`），以及 **爬樓層數（僅 Venu 3 與 Forerunner 265 顯示）**。

### B 類：3 個右側形狀槽位（支援全部 A 類＋以下單值指標）
- **`SlotChipTop`**（右上餅乾形狀，預設：身體能量）
- **`SlotChipMid`**（右中 4 葉幸運草形狀，預設：心率）
- **`SlotChipBot`**（右下藥丸形狀，預設：天氣與溫度）

額外單值資料：心率、天氣與溫度、體感溫度、今日移動距離、未讀通知數、下一次日出／日落時間、呼吸頻率、恢復時間、電量剩餘天數、第二時區（可自訂 `DualTimeOffset` UTC 偏移）、靜止心率、VO2 Max、留白／關閉。

---

## 支援裝置


- **目標裝置**：
  - `vivoactive6`（390×390 AMOLED）
  - `venu3`（454×454 AMOLED）
  - `fr265`（Forerunner 265，416×416 AMOLED）


---

## 專案目錄結構（符合 Garmin Connect IQ 標準規範）

```text
M3-You/
├── manifest.xml                 # Connect IQ App 清單（v1.1.0）、目標機型、權限與語系設定
├── monkey.jungle                # 編譯與裝置資源覆蓋設定
├── README.md                    # 專案說明文件
├── THIRD_PARTY_NOTICES.md       # 第三方字型版權與開源授權聲明
├── .gitignore                   # 排除編譯產物、開發者金鑰與暫存檔
├── source/                      # Monkey C 核心程式碼
│   ├── MaterialUi3App.mc        # AppBase 入口、Complications 生命週期與 Menu2 設定掛載
│   ├── MaterialUi3View.mc       # 主錶面與 AOD 繪製、14 套主題與三解析度版面配置
│   ├── DataFields.mc            # 5 槽位資料查詢、單位格式化、Complications 動態訂閱與防呆
│   ├── FieldIcons.mc            # 純 Dc 向量圖示繪製（Body Battery、Stress、11 種天氣等）
│   ├── HolidayEggs.mc           # 8 種公曆／農曆節日彩蛋計算與繪製
│   ├── SettingsMenu.mc          # 手錶端 WatchUi.Menu2 互動設定介面（含 14 套主題選單）
│   └── ColorUtils.mc            # 色彩混合與 AOD 降暗工具
├── resources/                   # 預設共用資源（vivoactive 6 基準）
│   ├── configs/watchface.xml    # 原生手錶編輯器樣式清單（Theme0–ThemeVioletGold）
│   ├── data/device.xml          # 裝置硬體能力旗標（預設無氣壓計）
│   ├── drawables/               # 啟動圖示（54×54）
│   ├── fonts/                   # 390×390 BMFont（time_digits / time_outline / time_mask / sec_digits）
│   ├── settings/                # 共用 properties.xml 與 vivoactive 6 設定選單
│   └── strings/                 # 英文語系字串
├── resources-round-416x416/     # 416×416 圓形螢幕專屬 BMFont 資源（Forerunner 265）
├── resources-round-454x454/     # 454×454 圓形螢幕高解析 BMFont 資源（Venu 3）
├── resources-fr265/             # Forerunner 265 專屬設定（爬樓層、氣壓計旗標、60×60 啟動圖示）
├── resources-venu3/             # Venu 3 專屬設定（含爬樓層與氣壓計旗標）
├── resources-icon-70/           # Venu 3 70×70 啟動圖示覆蓋（由 monkey.jungle 掛載）
├── resources-zht/               # 正體中文語系字串
├── store_assets/                # Connect IQ Store 上架圖片（封面、Hero Banner、10 張截圖）
├── docs/previews/               # 開發預覽圖、改前後對比、#10 焦糖蜜桃展示與主題／天氣圖示總覽
└── tools/                       # Python 字型生成、本機模擬預覽與上架圖產生腳本
    ├── gen_assets.py            # 生成 BMFont（Active / AOD / SDF Mask）與啟動圖示
    ├── render_preview.py        # 390×390 / 416×416 / 454×454 1:1 預覽圖與全 14 套主題 AOD OPR 檢測
    ├── gen_store_assets.py      # 產出全套 Connect IQ Store 上架圖片
    └── fonts/                   # 字型生成用來源 TTF 與授權全文（OFL.txt）
```

---

## 字型授權與免責聲明（Font Licenses & Disclaimer）

### 第三方開源字型授權
本專案使用以下開源字型製作自訂 BMFont 點陣資源，並依 **SIL Open Font License 1.1 (OFL-1.1)** 條款隨本儲存庫與 `.iq` 套件提供授權宣告：

- **Google Sans Flex**：`Copyright 2015 Google LLC. All Rights Reserved.` — SIL Open Font License 1.1
- **Roboto**：`Copyright 2011 The Roboto Project Authors (https://github.com/googlefonts/roboto-classic)` — SIL Open Font License 1.1

完整第三方字型清單與衍生資源說明請參閱 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)，SIL OFL 1.1 完整授權原文請參閱 [tools/fonts/OFL.txt](tools/fonts/OFL.txt)。

### 商標與非官方聯名免責聲明
「M3 You」為獨立開發，與 Google 或 Garmin 無任何隸屬關係，亦未獲得其背書。「Material Design」係 Google LLC 之商標；「Garmin」與「Connect IQ」係 Garmin Ltd. 或其子公司之商標。

"M3 You" is independently developed and is not affiliated with or endorsed by Google or Garmin. "Material Design" is a trademark of Google LLC. "Garmin" and "Connect IQ" are trademarks of Garmin Ltd. or its subsidiaries.
