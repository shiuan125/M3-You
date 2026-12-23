# M3 You — Garmin Connect IQ Watch Face

![M3 You Hero Banner](store_assets/hero_1440x720.png)

一款專為 Garmin AMOLED 圓形錶款打造的 **Material 3 Expressive** 風格錶面，結合 Google Sans Flex 圓潤氣泡雙層重疊時間、柔霧高對比幾何晶片、**9 套精心調校主題配色**、**5 個可自由替換的資料欄位槽位**、**8 種節日彩蛋**，以及專為 AMOLED 防烙印設計的 **空心細線 AOD 模式**。

---

## 核心特色

- **9 套 Material 3 主題配色（`#0`–`#8`）**：包含經典薰衣草紫、薄荷青檸綠、暖奶油珊瑚橘、櫻花粉丁香紫、薰衣草薄荷、矢車菊藍珊瑚橘、奶油黃薄荷綠、萊姆黃綠長春花紫，以及對角雙色 **#8 冰霧藍（Frost Blue）**；全部 9 套主題於亮屏皆採一致的俐落黑溝層疊效果（嚴格維持 `時十位 → 時個位 → 分十位 → 分個位 → 秒數膠囊` 圖層順序）。
- **5 個可替換資料欄位槽位（雙端即時同步）**：
  - 支援 **手機 Connect IQ App** 與 **手錶原生 `Menu2` 設定選單** 單一資料源同步，並妥善協調手錶 `WatchFaceConfig` 樣式切換，不再互相覆蓋。
  - **分機型硬體自動適配**：具備氣壓計的 `Venu 3` 與 `Forerunner 265` 納入 **爬樓層數** 選項；`vivoactive 6` 則於手機與手錶端選單皆自動隱藏不支援的爬樓層欄位。
- **100% 純 `Dc` 向量圖示系統**：
  - 客製 Garmin 官方風格 **身體能量**（舉手小人＋4 段漸粗外弧）、**壓力**（置中圓頭內鏤空閃電＋對稱圓肩，依各槽位底色精準鏤空）、實心圓心 8 射線太陽與 **11 種日夜單色幾何天氣圖示**（依日出／日落自動切換彎月）。
  - 零點陣圖示資源，390×390、416×416 與 454×454 三解析度完全等比縮放。
- **8 種節日限定彩蛋**：依公曆／農曆自動於小時數字右上角呈現應景小圖飾（聖誕節、元旦、萬聖節、復活節、農曆春節、端午節、中秋節、雙十節），可於設定自由開關，AOD 模式自動隱藏。
- **AMOLED 防烙印空心細線 AOD**：純黑背景、SDF 細線空心時間字型、全空心線稿指標與每分鐘 ±2px 防烙印平移，實測全 9 套主題亮點像素比例皆低於 **7.7%**（遠低於 10% AMOLED 安全門檻）。

---

## 視覺預覽

### 9 套主題配色總覽（vivoactive 6 · 390×390）

![9 Themes Overview](docs/previews/themes_overview.png)

### 自訂資料欄位與專屬 AOD 實機畫面（Venu 3 · 454×454）

| #3 櫻花粉丁香紫（晴夜彎月＋Venu 3 爬樓層） | #5 矢車菊藍珊瑚橘（自訂天氣／雙時區／壓力） | #8 冰霧藍（對角雙色純黑溝＋壓力） | 專屬 AOD（空心細線防烙印） |
| :---: | :---: | :---: | :---: |
| ![Theme 3 Sakura Night](store_assets/screenshot_04_theme3_sakura_lilac.png) | ![Theme 5 Cornflower Coral](store_assets/screenshot_06_theme5_cornflower_coral.png) | ![Theme 8 Frost Blue](store_assets/screenshot_09_theme8_frost_blue.png) | ![AOD Wireframe](store_assets/screenshot_10_aod_wireframe.png) |

### 11 種單色幾何日夜天氣圖示（亮屏 vs AOD）

![Weather Icons Overview](docs/previews/weather_icons_overview.png)

---

## 9 套固定主題清單

| ID | 英文名稱 | 繁體中文名稱 | 視覺風格 |
| :-: | --- | --- | --- |
| `0` | Lavender Mono | 薰衣草紫 | 柔霧紫單色層次、霧藍灰天氣膠囊 |
| `1` | Mint Lime | 薄荷青檸綠 | 清新薄荷綠＋萊姆亮綠 |
| `2` | Warm Cream Coral | 暖奶油珊瑚橘 | 暖奶油米黃＋珊瑚粉橘 |
| `3` | Sakura Lilac | 櫻花粉丁香紫 | 櫻花粉紅＋丁香紫 |
| `4` | Lavender Mint | 薰衣草薄荷 | 柔紫小時＋薄荷綠分鐘（招牌配色） |
| `5` | Cornflower Coral | 矢車菊藍珊瑚橘 | 矢車菊藍＋珊瑚橘高對比 |
| `6` | Butter Mint | 奶油黃薄荷綠 | 奶油黃＋薄荷綠清新撞色 |
| `7` | Lime Periwinkle | 萊姆黃綠長春花紫 | 萊姆黃綠＋長春花藍紫 |
| `8` | Frost Blue | 冰霧藍 | 對角冰藍／霧海藍交錯＋純黑溝重疊 |

---

## 5 個可替換資料欄位槽位

### A 類：2 個進度條槽位（僅限具比例進度之指標）
- **`SlotTopArc`**（右上弧形進度條，預設：電量）
- **`SlotBottomWave`**（底部弧形波紋進度條，預設：步數）

可選資料：電量、步數、身體能量、壓力、每週熱血時間、降雨機率、相對濕度、紫外線指數（UV）、久坐提示條、今日卡路里（可自訂 `CalorieGoal`），以及 **爬樓層數（僅 Venu 3 與 Forerunner 265 顯示）**。

### B 類：3 個右側晶片槽位（支援全部 A 類＋以下單值指標）
- **`SlotChipTop`**（右上 8 瓣餅乾晶片，預設：身體能量）
- **`SlotChipMid`**（右中 4 葉幸運草晶片，預設：心率）
- **`SlotChipBot`**（右下藥丸晶片，預設：天氣與溫度）

額外單值資料：心率、天氣與溫度、體感溫度、今日移動距離、未讀通知數、下一次日出／日落時間、呼吸頻率、恢復時間、電量剩餘天數、第二時區（可自訂 `DualTimeOffset` UTC 偏移）、靜止心率、VO2 Max、留白／關閉。

---

## 支援裝置與環境需求

- **目標裝置**：
  - `vivoactive6`（390×390 AMOLED）
  - `fr265`（Forerunner 265，416×416 AMOLED）
  - `venu3`（454×454 AMOLED）
- **最低 API 等級**：Connect IQ `minApiLevel="5.1.0"`（已於 Connect IQ SDK `9.3.1` 通過 `-l 3 -w` 嚴格型別編譯）
- **使用權限**：`SensorHistory`、`ComplicationSubscriber`、`UserProfile`
- **支援語系**：英文（`eng`）、繁體中文（`zht`）

---

## 專案目錄結構（符合 Garmin Connect IQ 標準規範）

```text
M3 You/
├── manifest.xml                 # Connect IQ App 清單、目標機型、權限與語系設定
├── monkey.jungle                # 編譯與裝置資源覆蓋設定
├── README.md                    # 專案說明文件
├── .gitignore                   # 排除編譯產物、開發者金鑰與暫存檔
├── source/                      # Monkey C 核心程式碼
│   ├── MaterialUi3App.mc        # AppBase 入口、Complications 生命週期與 Menu2 設定掛載
│   ├── MaterialUi3View.mc       # 主錶面與 AOD 繪製、9 套主題與雙解析度版面配置
│   ├── DataFields.mc            # 5 槽位資料查詢、單位格式化、Complications 動態訂閱與防呆
│   ├── FieldIcons.mc            # 純 Dc 向量圖示繪製（Body Battery、Stress、11 種天氣等）
│   ├── HolidayEggs.mc           # 8 種公曆／農曆節日彩蛋計算與繪製
│   ├── SettingsMenu.mc          # 手錶端 WatchUi.Menu2 互動設定介面
│   └── ColorUtils.mc            # 色彩混合與 AOD 降暗工具
├── resources/                   # 預設共用資源（vivoactive 6 基準）
│   ├── configs/watchface.xml    # 原生手錶編輯器樣式清單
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
├── resources-zht/               # 繁體中文語系字串
├── store_assets/                # Connect IQ Store 上架圖片（封面、Hero Banner、10 張截圖）
├── docs/previews/               # 開發預覽圖與主題／天氣圖示總覽
└── tools/                       # Python 字型生成、本機模擬預覽與上架圖產生腳本
    ├── gen_assets.py            # 生成 BMFont（Active / AOD / SDF Mask）與啟動圖示
    ├── render_preview.py        # 390×390 1:1 預覽圖與 AOD OPR 防烙印檢測
    ├── gen_store_assets.py      # 產出全套 Connect IQ Store 上架圖片
    └── fonts/                   # 字型生成用來源 TTF
```

---

## 本機編譯與打包

> **安全提醒**：切勿將 Garmin 開發者簽章私鑰（`developer_key` / `.der`）提交至 Git 儲存庫，`.gitignore` 已預設排除所有金鑰與 `bin/` 編譯產物。

先確認已安裝 Garmin Connect IQ SDK（含 `monkeyc`）與對應裝置檔（`vivoactive6`、`fr265`、`venu3`），於專案根目錄執行：

```powershell
# 1. 編譯 vivoactive 6（啟用最高嚴格型別檢查 -l 3 與完整警告 -w）
monkeyc -f monkey.jungle -d vivoactive6 -y "/path/to/developer_key" -o "bin/M3_You_vivoactive6.prg" -l 3 -w

# 2. 編譯 Forerunner 265
monkeyc -f monkey.jungle -d fr265 -y "/path/to/developer_key" -o "bin/M3_You_fr265.prg" -l 3 -w

# 3. 編譯 Venu 3
monkeyc -f monkey.jungle -d venu3 -y "/path/to/developer_key" -o "bin/M3_You_venu3.prg" -l 3 -w

# 4. 打包 Connect IQ Store 3 機型上架包 (.iq)
monkeyc -e -f monkey.jungle -y "/path/to/developer_key" -o "bin/M3_You.iq" -l 3 -w -r
```

---

## 開發與預覽工具（Python）

需要 Python 3 搭配 `Pillow` 與 `numpy`：

```powershell
# 重新生成 390x390 / 416x416 / 454x454 BMFont 與啟動圖示
python tools/gen_assets.py

# 重新產出 docs/previews/ 預覽圖並檢測全 9 套主題 AOD 亮點比例與 OPR
python tools/render_preview.py

# 重新產出 store_assets/ 全套 12 張上架圖片與天氣圖示總覽
python tools/gen_store_assets.py
```
