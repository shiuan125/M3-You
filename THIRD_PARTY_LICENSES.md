# Third-Party Licenses（第三方字型與授權清單）

本文件盤點 **M3 You** 專案原始碼儲存庫與 Connect IQ 應用程式套件（`.iq`）於 `resources*/fonts/` 衍生點陣字型資源中實際使用之全部第三方字型，據實記錄其字型名稱、用途、來源與原授權條款（皆經直接讀取來源字型檔內嵌 `name` 表查證）。所有字型軟體及其衍生點陣字型資源均依各自之授權條款釋出與分發。

---

## 一、隨儲存庫與 `.iq` 套件分發之第三方字型與衍生資源

| 字型名稱 | 來源檔 / 取得來源 | 專案內用途與衍生資源 | 版權宣告 | 原授權條款 |
| --- | --- | --- | --- | --- |
| **Google Sans Flex** (`Google Sans Flex Rounded 72pt Black`, `Version 5.000`) | Google Fonts（`GoogleSansFlex-Bubble.ttf`，未直接隨本儲存庫分發原始 TTF） | `resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `time_digits`、`time_outline`、`time_mask`（`.fnt` / `_0.png`）衍生點陣字型；亦用於 `store_assets/` Hero Banner 標題 | `Copyright 2015 Google LLC. All Rights Reserved.` | **SIL Open Font License 1.1 (OFL-1.1)**（<https://openfontlicense.org>，全文見 [licenses/OFL-1.1.txt](licenses/OFL-1.1.txt)） |
| **Roboto Bold** (`Roboto Bold`, `Version 3.015; 2026`) | Google Fonts `roboto-classic`（`Roboto-Bold.ttf`，未直接隨本儲存庫分發原始 TTF） | `resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `sec_digits`（`.fnt` / `_0.png`）衍生點陣字型 | `Copyright 2011 The Roboto Project Authors (https://github.com/googlefonts/roboto-classic)` | **SIL Open Font License 1.1 (OFL-1.1)**（<https://openfontlicense.org>，全文見 [licenses/OFL-1.1.txt](licenses/OFL-1.1.txt)） |
| **Roboto Condensed Bold** (`Roboto Condensed Bold`, `Version 2.000980; 2014`) | Garmin Connect IQ SDK 字型快取（`RobotoCondensed-Bold.ttf`，未直接隨本儲存庫分發原始 TTF） | `resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `ui_bold`、`ui_bold_sm`（`.fnt` / `_0.png`）衍生點陣字型，用於弧形日期、進度條標籤與資料欄位數值 | `Font data copyright Google 2014` | **Apache License, Version 2.0 (Apache-2.0)**（<http://www.apache.org/licenses/LICENSE-2.0>，全文見 [licenses/APACHE-2.0.txt](licenses/APACHE-2.0.txt)） |

> **註**：`resources/fonts/`、`resources-round-416x416/fonts/` 與 `resources-round-454x454/fonts/` 內之 `icons_md`、`icons_sm`（`.fnt` / `_0.png`）係由本專案原創以純程式繪製而成之單色幾何圖示，**未依賴任何第三方字型檔**，隨本專案原始碼一併採 GNU GPL-3.0 授權釋出。

---

## 二、Garmin 裝置執行期內建系統字型

本錶面於全機型繪製 UI 標籤、資料欄位數值與弧形文字時，均使用已打包之自訂 `ui_bold`／`ui_bold_sm` 衍生 BMFont（見第一節）；僅在極端情況 Graphics Pool 記憶體不足而退回水平文字，或繪製手錶系統設定選單（`WatchUi.Menu2`）時，才使用裝置內建預設字型（如 `FONT_SMALL`、`FONT_TINY`、`FONT_XTINY`）。上述字型均為 Garmin 裝置韌體既有資源，**未隨本儲存庫或 `.iq` 套件打包或分發**。
