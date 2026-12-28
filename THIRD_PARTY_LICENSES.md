# Third-Party Licenses（第三方字型與授權清單）

本文件盤點 **M3 You** 專案原始碼儲存庫與 Connect IQ 應用程式套件（`.iq`）於 `resources*/fonts/` 衍生點陣字型資源與 `tools/` 開發腳本中實際使用之全部第三方字型，據實記錄其字型名稱、用途、來源與原授權條款（皆經直接讀取來源字型檔內嵌 `name` 表查證）。所有字型軟體及其衍生點陣字型資源均依各自之授權條款釋出與分發。

---

## 一、隨儲存庫與 `.iq` 套件分發之第三方字型與衍生資源

| 字型名稱 | 來源檔 / 取得來源 | 專案內用途與衍生資源 | 版權宣告 | 原授權條款 |
| --- | --- | --- | --- | --- |
| **Google Sans Flex** (`Google Sans Flex Rounded 72pt Black`, `Version 5.000`) | `tools/fonts/GoogleSansFlex-Bubble.ttf`（Google Fonts） | 由 `tools/gen_assets.py` 生成 `resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `time_digits`、`time_outline`、`time_mask`（`.fnt` / `_0.png`）；亦用於 `tools/gen_store_assets.py` Hero Banner 標題 | `Copyright 2015 Google LLC. All Rights Reserved.` | **SIL Open Font License 1.1 (OFL-1.1)**（<https://openfontlicense.org>，全文見 [licenses/OFL-1.1.txt](licenses/OFL-1.1.txt) 及 [tools/fonts/OFL.txt](tools/fonts/OFL.txt)） |
| **Roboto Bold** (`Roboto Bold`, `Version 3.015; 2026`) | `tools/fonts/Roboto-Bold.ttf`（Google Fonts `roboto-classic`） | 由 `tools/gen_assets.py` 生成 `resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `sec_digits`（`.fnt` / `_0.png`）；亦作為 `tools/gen_ui_font.py` 與 `tools/gen_store_assets.py` 之備援字型 | `Copyright 2011 The Roboto Project Authors (https://github.com/googlefonts/roboto-classic)` | **SIL Open Font License 1.1 (OFL-1.1)**（<https://openfontlicense.org>，全文見 [licenses/OFL-1.1.txt](licenses/OFL-1.1.txt) 及 [tools/fonts/OFL.txt](tools/fonts/OFL.txt)） |
| **Roboto Condensed Bold** (`Roboto Condensed Bold`, `Version 2.000980; 2014`) | Garmin Connect IQ SDK 字型快取（`RobotoCondensed-Bold.ttf`，未直接隨本儲存庫分發原始 TTF） | 由 `tools/gen_ui_font.py` 生成 `resources/fonts/`、`resources-round-416x416/fonts/`、`resources-round-454x454/fonts/` 內之 `ui_bold`、`ui_bold_sm`（`.fnt` / `_0.png`），用於弧形日期、進度條標籤與資料欄位數值 | `Font data copyright Google 2014` | **Apache License, Version 2.0 (Apache-2.0)**（<http://www.apache.org/licenses/LICENSE-2.0>，全文見 [licenses/APACHE-2.0.txt](licenses/APACHE-2.0.txt)） |

> **註**：`resources/fonts/`、`resources-round-416x416/fonts/` 與 `resources-round-454x454/fonts/` 內之 `icons_md`、`icons_sm`（`.fnt` / `_0.png`）係由本專案 `tools/gen_icon_font.py` 以純程式幾何繪製而成，**未依賴任何第三方字型檔**，隨本專案原始碼一併採 GNU GPL-3.0 授權釋出。

---

## 二、僅供開發階段本機預覽與上架圖腳本使用之字型（未隨儲存庫或 `.iq` 分發）

以下字型僅於開發者本機執行 `tools/render_preview.py` 或 `tools/gen_store_assets.py` 時動態探測載入，**不包含於本儲存庫亦不打包進 `.iq` 應用程式套件**：

| 字型名稱 | 來源 | 用途 | 版權宣告 / 原授權條款 |
| --- | --- | --- | --- |
| **Bionic Bold** (`Bionici Bold`, v1.201) | Garmin Connect IQ SDK 字型快取（`Bionic_Bold.ttf`） | 僅保留於 `tools/font_resolver.py` 跨平台候選字型清單，供本機預覽工具（如 `tools/render_preview.py`）備援使用（`tools/gen_store_assets.py` 已改為模擬器實拍截圖），未隨儲存庫或 `.iq` 分發 | `Copyright (c) 2014 by Austen. All rights reserved.` — **SIL Open Font License 1.1 (OFL-1.1)**（<https://openfontlicense.org>，全文見 [licenses/OFL-1.1.txt](licenses/OFL-1.1.txt)） |
| **Segoe UI / Segoe UI Bold** (`segoeui.ttf` / `segoeuib.ttf`) | Windows 作業系統內建 | `tools/render_preview.py` 與 `tools/gen_store_assets.py` 本機英文標籤與 UI 預覽 | Microsoft 專有系統字型（Proprietary, Windows OS 內建），僅限開發者本機預覽使用，未再散布 |
| **Microsoft JhengHei / Bold** (`msjh.ttc` / `msjhbd.ttc`) | Windows 作業系統內建 | `tools/render_preview.py` 與 `tools/gen_store_assets.py` 本機正體中文預覽圖標題 | Microsoft / Monotype 專有系統字型（Proprietary, Windows OS 內建），僅限開發者本機預覽使用，未再散布 |
| **跨平台備援系統字型**（macOS PingFang / SF / Helvetica Neue；Linux Noto Sans CJK / DejaVu Sans / Liberation Sans 等） | 各作業系統內建或本機套件安裝 | 非 Windows 環境執行預覽與上架圖腳本時之自動備援字型 | 依各作業系統或字型套件原授權條款，未隨本儲存庫分發 |

---

## 三、Garmin 裝置執行期內建系統字型

本錶面於全機型繪製 UI 標籤、資料欄位數值與弧形文字時，均使用已打包之自訂 `ui_bold`／`ui_bold_sm` 衍生 BMFont（見第一節）；僅在極端情況 Graphics Pool 記憶體不足而退回水平文字，或繪製手錶系統設定選單（`WatchUi.Menu2`）時，才使用裝置內建預設字型（如 `FONT_SMALL`、`FONT_TINY`、`FONT_XTINY`）。上述字型均為 Garmin 裝置韌體既有資源，**未隨本儲存庫或 `.iq` 套件打包或分發**。
