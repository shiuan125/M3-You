# Third-Party Notices（第三方開源授權聲明）

本專案（M3 You）之原始碼儲存庫與 Connect IQ 應用程式套件（`.iq`）包含或衍生自以下第三方開源字型資源。所有字型軟體及其衍生點陣字型資源均依各自之授權條款釋出與分發。

---

## 隨儲存庫與 `.iq` 套件分發之第三方字型

### 1. Google Sans Flex
- **來源字型檔**：`tools/fonts/GoogleSansFlex-Bubble.ttf`（內部字型名稱：`Google Sans Flex Rounded 72pt Black`，`Version 5.000`）
- **衍生點陣資源（BMFont）**：`resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `time_digits`、`time_outline`、`time_mask`（`.fnt` 與 `_0.png`）
- **版權宣告**：`Copyright 2015 Google LLC. All Rights Reserved.`
- **授權條款**：SIL Open Font License 1.1 (OFL-1.1)
- **授權連結**：<https://openfontlicense.org>
- **授權全文**：[tools/fonts/OFL.txt](tools/fonts/OFL.txt)

### 2. Roboto
- **來源字型檔**：`tools/fonts/Roboto-Bold.ttf`（內部字型名稱：`Roboto Bold`，`Version 3.015; 2026`）
- **衍生點陣資源（BMFont）**：`resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `sec_digits`（`.fnt` 與 `_0.png`）
- **版權宣告**：`Copyright 2011 The Roboto Project Authors (https://github.com/googlefonts/roboto-classic)`
- **授權條款**：SIL Open Font License 1.1 (OFL-1.1)
- **授權連結**：<https://openfontlicense.org>
- **授權全文**：[tools/fonts/OFL.txt](tools/fonts/OFL.txt)

---

## 裝置內建系統字型說明

本錶面在手錶端繪製日期、弧形數值、資料欄位與步數時，係透過 Garmin Connect IQ SDK 呼叫手錶韌體內建向量字型（包含 `RobotoCondensedBold`、`BionicBold`、`RobotoRegular` 等）及系統內建點陣字型常數（`FONT_SMALL`、`FONT_TINY`、`FONT_XTINY`）。上述字型均屬於 Garmin 裝置作業系統既有資源，**未隨本儲存庫或 `.iq` 套件打包或分發**。
