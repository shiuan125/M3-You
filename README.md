# M3 You — Garmin Connect IQ Watch Face

![M3 You Hero Banner](store_assets/hero_1440x720.png)

一款專為 Garmin AMOLED 圓形錶款打造的 **Material 3 Expressive** 風格錶面，結合 Google Sans Flex 圓潤氣泡雙層重疊時間、柔霧高對比幾何形狀、**15 套精心調校主題配色**、**5 個可自由替換的資料欄位槽位**、**8 種節日彩蛋**，以及專為 AMOLED 防烙印設計的 **空心細線 AOD 模式**。

---

## 核心特色

- **15 套 Material 3 主題配色（`#1`–`#15`，設定值 `0`–`14`）**：
  - 涵蓋薰衣草紫、薄荷青檸綠、暖奶油珊瑚橘、櫻花粉丁香紫、薰衣草薄荷、矢車菊藍珊瑚橘、奶油黃薄荷綠、萊姆黃綠長春花紫、冰霧藍、焦糖蜜桃、冷石墨灰、暖卵石灰、非常莓好、紫羅蘭金，以及全新第 15 套 **摩卡可可**（柔霧燕麥米搭絲絨摩卡棕與暖深焙可可色調）。
- **5 個可替換資料欄位槽位（雙端即時同步）**：
  - 支援 **手機 Connect IQ App** 與 **手錶原生 `Menu2` 設定選單** 單一資料源同步，並妥善協調手錶 `WatchFaceConfig` 樣式切換，不再互相覆蓋。
  - **分機型硬體自動適配**：具備氣壓計的 `Venu 3` 與 `Forerunner 265` 納入 **爬樓層數** 選項；`vívoactive 6` 則於手機與手錶端選單皆自動隱藏不支援的爬樓層欄位。
  - **第二時區支援全球 39 個標準 UTC 時區**：`DualTimeOffset` 採總偏移分鐘數（`-720`～`+840`），完整支援含 `:30`／`:45`（如 `UTC+5:30`、`UTC+5:45`、`UTC-3:30`、`UTC+9:30`）在內的 39 個標準時區，並自動無痛遷移舊版整點小時設定。

---

## 視覺預覽

### 15 套主題配色總覽（vívoactive 6 · 390×390 模擬器實拍）

![15 Themes Real Simulator Overview](docs/previews/themes_overview.png)

### 自訂資料欄位與專屬 AOD 實機畫面（vívoactive 6 · 模擬器實拍）

| #6 矢車菊藍珊瑚橘（降雨／通知／雙時區／日落／壓力） | #7 奶油黃薄荷綠（熱血時間／卡路里／壓力／久坐 v6） | #9 冰霧藍（對角雙色純黑溝＋距離／VO2 Max／恢復） | 專屬 AOD（空心細線防烙印） |
| :---: | :---: | :---: | :---: |
| ![Theme 6 Cornflower Coral Custom](store_assets/screenshot_06_theme5_cornflower_coral.png) | ![Theme 7 Butter Mint Custom](store_assets/screenshot_07_theme6_butter_mint.png) | ![Theme 9 Frost Blue Custom](store_assets/screenshot_09_theme8_frost_blue.png) | ![AOD Wireframe](store_assets/screenshot_10_aod_wireframe.png) |

---

## 15 套固定主題清單（`#1`–`#15`，程式與設定檔內部索引對應 `0`–`14`）

| 編號 | 設定值 | 英文名稱 | 正體中文名稱 | 視覺風格 |
| :-: | :-: | --- | --- | --- |
| `1` | `0` | Lavender Mono | 薰衣草紫 | 柔霧紫單色漸層風格 |
| `2` | `1` | Mint Lime | 薄荷青檸綠 | 清新薄荷綠搭萊姆亮綠 |
| `3` | `2` | Warm Cream Coral | 暖奶油珊瑚橘 | 暖奶油米黃搭珊瑚粉橘 |
| `4` | `3` | Sakura Lilac | 櫻花粉丁香紫 | 柔美櫻花粉搭丁香紫 |
| `5` | `4` | Lavender Mint | 薰衣草薄荷 | 柔霧紫搭薄荷綠（招牌配色） |
| `6` | `5` | Cornflower Coral | 矢車菊藍珊瑚橘 | 矢車菊藍搭珊瑚橘高對比 |
| `7` | `6` | Butter Mint | 奶油黃薄荷綠 | 奶油黃搭薄荷綠清新撞色 |
| `8` | `7` | Lime Periwinkle | 萊姆黃綠長春花紫 | 萊姆黃綠搭長春花藍紫 |
| `9` | `8` | Frost Blue | 冰霧藍 | 冰藍與霧海藍對角雙色交錯 |
| `10` | `9` | Caramel Peach | 焦糖蜜桃 | 暖陶土蜜桃與焦糖棕對角雙色 |
| `11` | `10` | Cool Graphite | 冷石墨灰 | 冷藍灰與銀灰上下雙色質感 |
| `12` | `11` | Warm Stone | 暖卵石灰 | 暖灰褐與卵石色上下雙色質感 |
| `13` | `12` | Berry Berry Berry Good | 非常莓好 | 藍莓紫、草莓粉與覆盆莓高對比莓果色 |
| `14` | `13` | Violet Gold | 紫羅蘭金 | 經典紫金高對比，鮮亮紫羅蘭搭冠軍金黃 |
| `15` | `14` | Mocha Cocoa | 摩卡可可 | 濃郁咖啡館摩卡色調，燕麥米搭絲絨摩卡棕 |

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

額外單值資料：心率、天氣與溫度、體感溫度、今日移動距離、未讀通知數、下一次日出／日落時間、呼吸頻率、恢復時間、電量剩餘天數、第二時區（支援全球 39 個標準 UTC 時區，含 `:30`／`:45` 偏移）、靜止心率、VO2 Max、留白／關閉。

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
├── manifest.xml                 # Connect IQ App 清單、目標機型、權限與語系設定
├── monkey.jungle                # 編譯與裝置資源覆蓋設定
├── LICENSE                      # GNU General Public License v3.0 授權全文
├── licenses/                    # 第三方開源授權原文（APACHE-2.0.txt、OFL-1.1.txt）
├── README.md                    # 專案說明文件
├── THIRD_PARTY_LICENSES.md      # 第三方字型與授權完整盤點清單
├── .gitignore                   # 排除編譯產物、開發者金鑰與暫存檔
├── source/                      # Monkey C 核心程式碼
│   ├── MaterialUi3App.mc        # AppBase 入口、Complications 生命週期、編輯器模式偵測與 Menu2 掛載
│   ├── MaterialUi3View.mc       # 主錶面與 AOD 繪製、15 套主題與三解析度版面
│   ├── CurvedTextCache.mc       # 做法 3B 三弧（左上日期、右上欄位、底部步數）離屏緩衝快取
│   ├── DataFields.mc            # 5 槽位資料查詢、54/54 天氣映射、39 時區遷移、Complications 日出日落與防呆
│   ├── FieldIcons.mc            # 32 種 Icon BMFont 查詢繪製與動態向量圖示（電池、日夜天氣備援等）
│   ├── HolidayEggs.mc           # 8 種公曆／農曆節日彩蛋（Rez.JsonData 分節日延遲載入與單日快取）
│   ├── SettingsMenu.mc          # 手錶端 WatchUi.Menu2 互動設定介面（15 套主題、5 槽位、39 時區）
│   ├── ColorUtils.mc            # 色彩混合與 AOD 降暗工具
│   └── DebugLog.mc              # (:debug)/(:release) 條件編譯節流除錯日誌（Release 零開銷）
├── resources/                   # 預設共用資源（vívoactive 6 基準）
│   ├── configs/watchface.xml    # 原生手錶編輯器樣式清單（Theme0–ThemeMochaCocoa）
│   ├── data/device.xml          # 裝置硬體能力旗標（預設無氣壓計）
│   ├── drawables/               # 啟動圖示（54×54）
│   ├── fonts/                   # 390×390 BMFont（time_* / sec_digits / ui_bold* / icons_md / icons_sm）
│   ├── json/                    # HolidayEggs 延遲載入 JSON（jsonData.xml、lunar.json、8 節日幾何檔）
│   ├── settings/                # 共用 properties.xml 與 vívoactive 6 設定選單
│   └── strings/                 # 英文語系字串
├── resources-round-416x416/     # 416×416 圓形螢幕專屬 BMFont 資源（Forerunner 265）
├── resources-round-454x454/     # 454×454 圓形螢幕高解析 BMFont（time_* / sec_digits / ui_bold* / icons_*）
├── resources-fr265/             # Forerunner 265 專屬設定（爬樓層、氣壓計旗標、60×60 啟動圖示）
├── resources-venu3/             # Venu 3 專屬設定（含爬樓層與氣壓計旗標）
├── resources-icon-70/           # Venu 3 70×70 啟動圖示覆蓋（由 monkey.jungle 掛載）
├── resources-zht/               # 正體中文語系字串
├── store_assets/                # Connect IQ Store 模擬器實拍上架圖（封面、Hero Banner、16 張實拍截圖）
├── docs/previews/               # 15 套主題實拍總覽與開發預覽紀錄圖
└── tools/                       # Python 字型／圖示圖集生成與商店實拍組版腳本
    ├── font_resolver.py         # 跨平台字型解析模組（支援 CLI --font / --font-dir 與環境變數）
    ├── gen_assets.py            # 生成時間 BMFont（Active / AOD / SDF Mask / 秒數）與啟動圖示
    ├── gen_ui_font.py           # 生成做法 3B RobotoCondensed-Bold BMFont（ui_bold / ui_bold_sm）
    ├── gen_icon_font.py         # 生成 32 種靜態單色圖示 BMFont（icons_md / icons_sm，含久坐 v6）
    ├── gen_store_assets.py      # 由模擬器實拍截圖組版產出全套 store_assets 與 15 套總覽圖
    ├── render_preview.py        # 本機開發對照預覽與 AOD OPR 輔助檢測腳本
    └── fonts/                   # 字型生成用來源 TTF 與授權全文（OFL.txt）
```

---

## 開發與工具腳本（跨平台字型解析）

`tools/` 下所有字型與素材生成腳本皆共用 `tools/font_resolver.py`，不寫死 Windows 絕對路徑，支援 Windows／macOS／Linux 自動搜尋（優先順序：CLI／環境變數 → `tools/fonts/` → Garmin Connect IQ SDK 字型快取 → 系統字型目錄 → `fc-match`）：

- **CLI 參數覆寫**：`--font <path/to/font.ttf>`、`--font-dir <dir>`（可重複指定多個目錄）
- **環境變數覆寫**：`M3_FONT_PATH`、`M3_FONT_DIR`
- **商店實拍素材組版**：`python tools/gen_store_assets.py --sim-dir <simulator_captures_dir>`（100% 讀取真實模擬器截圖組版）

---

## 授權條款（License）

本專案原始碼採用 **GNU General Public License v3.0 (GPL-3.0)** 授權條款釋出：

- `Copyright (C) 2026 shiuan125`
- 完整授權條文請參閱 [LICENSE](LICENSE)。
- 第三方字型來源與原授權歸屬請參閱 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)（完整授權原文見 [licenses/OFL-1.1.txt](licenses/OFL-1.1.txt) 與 [licenses/APACHE-2.0.txt](licenses/APACHE-2.0.txt)）。

This project's source code is licensed under the **GNU General Public License v3.0 (GPL-3.0)** — `Copyright (C) 2026 shiuan125`. See [LICENSE](LICENSE) for the full license text and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) for third-party font attributions and licenses.

---

## 商標與非官方聯名免責聲明（Disclaimer）

「M3 You」為獨立開發，與 Google 或 Garmin 無任何隸屬關係，亦未獲得其背書。「Material Design」係 Google LLC 之商標；「Garmin」與「Connect IQ」係 Garmin Ltd. 或其子公司之商標。

"M3 You" is independently developed and is not affiliated with or endorsed by Google or Garmin. "Material Design" is a trademark of Google LLC. "Garmin" and "Connect IQ" are trademarks of Garmin Ltd. or its subsidiaries.
