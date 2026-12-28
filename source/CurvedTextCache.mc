import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// =============================================================================
// CurvedTextCache (Approach 3B):
// Floating-point tangent-rotated BMFont glyph blitting via drawBitmap2() +
// AffineTransform + FILTER_MODE_BILINEAR into a tight-AABB transparent
// offscreen BufferedBitmap cache.
//
// - Zero per-second rotations when cache key matches.
// - Reuses the same offscreen BufferedBitmap in place whenever possible.
// - Supports both clockwise top arcs (date / top-right field) and
//   counter-clockwise bottom smile arcs (bottom steps/progress).
// - Supports direct rotation blitting without persistent cache (e.g. AOD top-right
//   field after releasing its Graphics Pool buffer on sleep).
// - Reuses a single tiny shared single-glyph scratch BufferedBitmap across all
//   instances (lazy allocation, reused in-place when large enough, auto-rebuilt
//   if evicted from the Graphics Pool) to eliminate per-minute AOD allocations.
// - Safe fallback to dc.drawText() if drawBitmap2 / createBufferedBitmap fails.
// =============================================================================
class CurvedTextCache {
    // Shared tiny single-glyph scratch bitmap reused across all CurvedTextCache instances
    private static var _sharedScratchRef as Graphics.BufferedBitmapReference or Null = null;
    private static var _sharedScratchW as Number = 0;
    private static var _sharedScratchH as Number = 0;

    // Shared AffineTransform singleton + drawBitmap2 options (setToTranslation resets all 6 elements)
    private static var _sharedXform as Graphics.AffineTransform or Null = null;
    private static var _sharedDrawOpts as { :transform as Graphics.AffineTransform, :filterMode as Graphics.FilterMode } or Null = null;

    // Shared reusable scratch arrays for glyph layout (grow-on-demand, zero steady-state allocations)
    private static var _sharedCap as Number = 0;
    private static var _sharedChars as Array<String or Null> = [] as Array<String or Null>;
    private static var _sharedCharWidths as Array<Float> = [] as Array<Float>;
    private static var _sharedGlyphRelX as Array<Float> = [] as Array<Float>;
    private static var _sharedGlyphRelY as Array<Float> = [] as Array<Float>;
    private static var _sharedGlyphRot as Array<Float> = [] as Array<Float>;

    private var _bufRef as Graphics.BufferedBitmapReference or Null = null;
    private var _bufW as Number = 0;
    private var _bufH as Number = 0;
    private var _drawX as Number = 0;
    private var _drawY as Number = 0;

    // Cache invalidation key
    private var _keyText as String = "";
    private var _keyColor as Number = -1;
    private var _keyCenterDeg10 as Number = -99999;
    private var _keyRadius10 as Number = -1;
    private var _keyIsCCW as Boolean = false;
    private var _keyFontTag as Number = -1;

    function initialize() {
    }

    // Release offscreen BufferedBitmap back to the Graphics Pool
    function release() as Void {
        _bufRef = null;
        _bufW = 0;
        _bufH = 0;
        _keyText = "";
        _keyColor = -1;
    }

    // Draw curved text using the tight-AABB offscreen cache.
    // cx, cy are the screen center coordinates (including any AOD burn-in shift).
    function drawCached(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        centerDeg as Float,
        text as String,
        font as WatchUi.FontResource,
        fontTag as Number,
        color as Number,
        isCCW as Boolean
    ) as Void {
        if (text.length() == 0) {
            return;
        }

        if (!canUseTransformBlit(dc)) {
            drawFallbackText(dc, cx, cy, radius, centerDeg, text, font, color);
            return;
        }

        var cDeg10 = Math.round(centerDeg * 10.0f).toNumber();
        var rad10  = Math.round(radius * 10.0f).toNumber();

        var buf = getLiveBuffer();
        var keyMatch = (
            buf != null &&
            text.equals(_keyText) &&
            color == _keyColor &&
            cDeg10 == _keyCenterDeg10 &&
            rad10 == _keyRadius10 &&
            isCCW == _keyIsCCW &&
            fontTag == _keyFontTag
        );

        if (!keyMatch) {
            buf = rebuildCache(dc, radius, centerDeg, text, font, fontTag, color, isCCW, cDeg10, rad10);
        }

        if (buf != null) {
            dc.drawBitmap(
                Math.round(cx).toNumber() + _drawX,
                Math.round(cy).toNumber() + _drawY,
                buf
            );
        } else {
            drawFallbackText(dc, cx, cy, radius, centerDeg, text, font, color);
        }
    }

    // Draw curved text directly onto target dc without keeping a persistent
    // offscreen cache (used for AOD top-right arc while its cache is released).
    function drawDirect(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        centerDeg as Float,
        text as String,
        font as WatchUi.FontResource,
        color as Number,
        isCCW as Boolean
    ) as Void {
        if (text.length() == 0) {
            return;
        }

        if (!canUseTransformBlit(dc)) {
            drawFallbackText(dc, cx, cy, radius, centerDeg, text, font, color);
            return;
        }

        var ok = renderGlyphsRotated(dc, cx, cy, radius, centerDeg, text, font, color, isCCW);
        if (!ok) {
            drawFallbackText(dc, cx, cy, radius, centerDeg, text, font, color);
        }
    }

    private function canUseTransformBlit(dc as Graphics.Dc) as Boolean {
        return (
            (dc has :drawBitmap2) &&
            (Graphics has :createBufferedBitmap) &&
            (Graphics has :AffineTransform)
        );
    }

    private function getLiveBuffer() as Graphics.BufferedBitmap or Null {
        var ref = _bufRef;
        if (ref == null) {
            return null;
        }
        try {
            var raw = ref.get();
            if (raw instanceof Graphics.BufferedBitmap) {
                return raw as Graphics.BufferedBitmap;
            }
        } catch (ex) {
            DebugLog.logCatch("ctb", ex);
            _bufRef = null;
        }
        return null;
    }

    private function rebuildCache(
        dc as Graphics.Dc,
        radius as Float,
        centerDeg as Float,
        text as String,
        font as WatchUi.FontResource,
        fontTag as Number,
        color as Number,
        isCCW as Boolean,
        cDeg10 as Number,
        rad10 as Number
    ) as Graphics.BufferedBitmap or Null {
        var len = text.length();
        var fontH = dc.getFontHeight(font).toFloat();
        if (fontH < 1.0f) {
            return null;
        }

        // Measure per-character widths and total arc span into shared reusable scratch arrays
        ensureGlyphScratchCapacity(len);
        var chars = _sharedChars;
        var charWidths = _sharedCharWidths;
        var totalW = 0.0f;
        var maxCharW = 1;
        for (var i = 0; i < len; i++) {
            var sub = text.substring(i, i + 1);
            chars[i] = sub;
            var cw = (sub != null) ? dc.getTextWidthInPixels(sub, font) : 0;
            charWidths[i] = cw.toFloat();
            totalW += cw.toFloat();
            if (cw > maxCharW) {
                maxCharW = cw;
            }
        }
        if (totalW <= 0.0f) {
            return null;
        }

        var degPerPx = ((180.0 / Math.PI) / radius).toFloat();
        var totalDeg = totalW * degPerPx;
        var curDeg = isCCW ? (centerDeg - totalDeg * 0.5f) : (centerDeg + totalDeg * 0.5f);

        // Compute tight AABB around all rotated non-space glyphs (relative to center 0,0)
        var minX = 10000.0f;
        var minY = 10000.0f;
        var maxX = -10000.0f;
        var maxY = -10000.0f;
        var hasVisible = false;

        var hh = fontH * 0.5f + 1.0f;
        var glyphRelX = _sharedGlyphRelX;
        var glyphRelY = _sharedGlyphRelY;
        var glyphRot  = _sharedGlyphRot;

        for (var i = 0; i < len; i++) {
            var cwF = charWidths[i];
            var spanDeg = cwF * degPerPx;
            var charDeg = isCCW ? (curDeg + spanDeg * 0.5f) : (curDeg - spanDeg * 0.5f);
            curDeg = isCCW ? (curDeg + spanDeg) : (curDeg - spanDeg);

            var posRad = Math.toRadians(charDeg);
            var rx = (radius * Math.cos(posRad)).toFloat();
            var ry = (-radius * Math.sin(posRad)).toFloat();
            var rotDeg = isCCW ? (270.0f - charDeg) : (90.0f - charDeg);
            var rotRad = Math.toRadians(rotDeg).toFloat();

            glyphRelX[i] = rx;
            glyphRelY[i] = ry;
            glyphRot[i]  = rotRad;

            var ch = chars[i];
            if (ch == null || ch.equals(" ")) {
                continue;
            }
            hasVisible = true;

            var hw = cwF * 0.5f + 1.0f;
            var cAbs = Math.cos(rotRad).toFloat();
            if (cAbs < 0.0f) { cAbs = -cAbs; }
            var sAbs = Math.sin(rotRad).toFloat();
            if (sAbs < 0.0f) { sAbs = -sAbs; }
            var ex = hw * cAbs + hh * sAbs;
            var ey = hw * sAbs + hh * cAbs;

            if (rx - ex < minX) { minX = rx - ex; }
            if (rx + ex > maxX) { maxX = rx + ex; }
            if (ry - ey < minY) { minY = ry - ey; }
            if (ry + ey > maxY) { maxY = ry + ey; }
        }

        if (!hasVisible) {
            return null;
        }

        var pad = 2.0f;
        var boxMinX = Math.floor(minX - pad).toNumber();
        var boxMinY = Math.floor(minY - pad).toNumber();
        var boxMaxX = Math.ceil(maxX + pad).toNumber();
        var boxMaxY = Math.ceil(maxY + pad).toNumber();
        var needW = boxMaxX - boxMinX;
        var needH = boxMaxY - boxMinY;
        if (needW < 4) { needW = 4; }
        if (needH < 4) { needH = 4; }

        // Reuse existing offscreen buffer in-place when dimensions fit tightly
        var buf = getLiveBuffer();
        var canReuse = (
            buf != null &&
            needW <= _bufW &&
            needH <= _bufH &&
            _bufW <= needW + 36 &&
            _bufH <= needH + 24
        );

        if (!canReuse) {
            _bufRef = null;
            buf = null;
            try {
                var newRef = Graphics.createBufferedBitmap({
                    :width => needW,
                    :height => needH,
                    :alphaBlending => Graphics.ALPHA_BLENDING_FULL
                });
                var raw = newRef.get();
                if (raw instanceof Graphics.BufferedBitmap) {
                    _bufRef = newRef;
                    _bufW = needW;
                    _bufH = needH;
                    buf = raw as Graphics.BufferedBitmap;
                }
            } catch (ex) {
                DebugLog.logCatch("ctb", ex);
                _bufRef = null;
                return null;
            }
        }

        if (buf == null) {
            return null;
        }

        // Clear offscreen buffer to 100% transparent background
        var bufDc = buf.getDc();
        bufDc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        bufDc.clear();

        // Reuse shared tiny single-glyph scratch buffer (lazy-created, auto-rebuilt if evicted)
        var charBufW = maxCharW + 6;
        var charBufH = fontH.toNumber() + 6;
        var charBuf = getSharedScratchBitmap(charBufW, charBufH);
        if (charBuf == null) {
            return null;
        }

        var charDc = charBuf.getDc();
        var scratchW = charBuf.getWidth();
        var scratchH = charBuf.getHeight();
        var pivotXi = scratchW / 2;
        var pivotYi = scratchH / 2;
        var pivotX = pivotXi.toFloat();
        var pivotY = pivotYi.toFloat();
        var xform = getSharedTransform();
        var drawOpts = getSharedDrawOpts(xform);

        for (var i = 0; i < len; i++) {
            var ch = chars[i];
            if (ch == null || ch.equals(" ")) {
                continue;
            }

            charDc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
            charDc.clear();
            charDc.setColor(color, Graphics.COLOR_TRANSPARENT);
            charDc.drawText(
                pivotXi,
                pivotYi,
                font,
                ch,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );

            var dstX = glyphRelX[i] - boxMinX.toFloat();
            var dstY = glyphRelY[i] - boxMinY.toFloat();
            xform.setToTranslation(dstX, dstY);
            xform.rotate(glyphRot[i]);
            xform.translate(-pivotX, -pivotY);

            bufDc.drawBitmap2(0, 0, charBuf, drawOpts);
        }

        _drawX = boxMinX;
        _drawY = boxMinY;
        _keyText = text;
        _keyColor = color;
        _keyCenterDeg10 = cDeg10;
        _keyRadius10 = rad10;
        _keyIsCCW = isCCW;
        _keyFontTag = fontTag;

        return buf;
    }

    private function renderGlyphsRotated(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        centerDeg as Float,
        text as String,
        font as WatchUi.FontResource,
        color as Number,
        isCCW as Boolean
    ) as Boolean {
        var len = text.length();
        var fontH = dc.getFontHeight(font).toFloat();
        if (fontH < 1.0f) {
            return false;
        }

        ensureGlyphScratchCapacity(len);
        var chars = _sharedChars;
        var charWidths = _sharedCharWidths;
        var totalW = 0.0f;
        var maxCharW = 1;
        for (var i = 0; i < len; i++) {
            var sub = text.substring(i, i + 1);
            chars[i] = sub;
            var cw = (sub != null) ? dc.getTextWidthInPixels(sub, font) : 0;
            charWidths[i] = cw.toFloat();
            totalW += cw.toFloat();
            if (cw > maxCharW) {
                maxCharW = cw;
            }
        }
        if (totalW <= 0.0f) {
            return false;
        }

        var charBufW = maxCharW + 6;
        var charBufH = fontH.toNumber() + 6;
        var charBuf = getSharedScratchBitmap(charBufW, charBufH);
        if (charBuf == null) {
            return false;
        }

        var charDc = charBuf.getDc();
        var scratchW = charBuf.getWidth();
        var scratchH = charBuf.getHeight();
        var pivotXi = scratchW / 2;
        var pivotYi = scratchH / 2;
        var pivotX = pivotXi.toFloat();
        var pivotY = pivotYi.toFloat();
        var xform = getSharedTransform();
        var drawOpts = getSharedDrawOpts(xform);

        var degPerPx = ((180.0 / Math.PI) / radius).toFloat();
        var totalDeg = totalW * degPerPx;
        var curDeg = isCCW ? (centerDeg - totalDeg * 0.5f) : (centerDeg + totalDeg * 0.5f);

        for (var i = 0; i < len; i++) {
            var cwF = charWidths[i];
            var spanDeg = cwF * degPerPx;
            var charDeg = isCCW ? (curDeg + spanDeg * 0.5f) : (curDeg - spanDeg * 0.5f);
            curDeg = isCCW ? (curDeg + spanDeg) : (curDeg - spanDeg);

            var ch = chars[i];
            if (ch == null || ch.equals(" ")) {
                continue;
            }

            var posRad = Math.toRadians(charDeg);
            var dstX = cx + (radius * Math.cos(posRad)).toFloat();
            var dstY = cy - (radius * Math.sin(posRad)).toFloat();
            var rotDeg = isCCW ? (270.0f - charDeg) : (90.0f - charDeg);
            var rotRad = Math.toRadians(rotDeg).toFloat();

            charDc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
            charDc.clear();
            charDc.setColor(color, Graphics.COLOR_TRANSPARENT);
            charDc.drawText(
                pivotXi,
                pivotYi,
                font,
                ch,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );

            xform.setToTranslation(dstX, dstY);
            xform.rotate(rotRad);
            xform.translate(-pivotX, -pivotY);

            dc.drawBitmap2(0, 0, charBuf, drawOpts);
        }

        return true;
    }

    private static function getSharedTransform() as Graphics.AffineTransform {
        var xf = _sharedXform;
        if (xf == null) {
            xf = new Graphics.AffineTransform();
            _sharedXform = xf;
        }
        return xf;
    }

    private static function getSharedDrawOpts(
        xform as Graphics.AffineTransform
    ) as { :transform as Graphics.AffineTransform, :filterMode as Graphics.FilterMode } {
        var opts = _sharedDrawOpts;
        if (opts == null) {
            opts = {
                :transform => xform,
                :filterMode => Graphics.FILTER_MODE_BILINEAR
            };
            _sharedDrawOpts = opts;
        }
        return opts;
    }

    private static function ensureGlyphScratchCapacity(len as Number) as Void {
        if (len <= _sharedCap) {
            return;
        }
        var newCap = (len < 16) ? 16 : len;
        _sharedChars      = new Array<String or Null>[newCap];
        _sharedCharWidths = new Array<Float>[newCap];
        _sharedGlyphRelX  = new Array<Float>[newCap];
        _sharedGlyphRelY  = new Array<Float>[newCap];
        _sharedGlyphRot   = new Array<Float>[newCap];
        _sharedCap        = newCap;
    }

    // Obtain or lazily allocate the shared tiny single-glyph scratch bitmap.
    // Reuses the existing buffer in-place when dimensions are sufficient,
    // and automatically rebuilds it if evicted by the Graphics Pool (get() == null).
    private static function getSharedScratchBitmap(minW as Number, minH as Number) as Graphics.BufferedBitmap or Null {
        var ref = _sharedScratchRef;
        if (ref != null && _sharedScratchW >= minW && _sharedScratchH >= minH) {
            try {
                var raw = ref.get();
                if (raw instanceof Graphics.BufferedBitmap) {
                    return raw as Graphics.BufferedBitmap;
                }
            } catch (ex) {
                DebugLog.logCatch("ctb", ex);
            }
            // Evicted or invalid: clear before rebuilding
            _sharedScratchRef = null;
        }

        var allocW = (minW > _sharedScratchW) ? minW : _sharedScratchW;
        var allocH = (minH > _sharedScratchH) ? minH : _sharedScratchH;
        // Release previous reference first to avoid holding two scratch buffers simultaneously
        _sharedScratchRef = null;
        _sharedScratchW = 0;
        _sharedScratchH = 0;

        try {
            var newRef = Graphics.createBufferedBitmap({
                :width => allocW,
                :height => allocH,
                :alphaBlending => Graphics.ALPHA_BLENDING_FULL
            });
            var newRaw = newRef.get();
            if (newRaw instanceof Graphics.BufferedBitmap) {
                _sharedScratchRef = newRef;
                _sharedScratchW = allocW;
                _sharedScratchH = allocH;
                return newRaw as Graphics.BufferedBitmap;
            }
        } catch (ex) {
            DebugLog.logCatch("ctb", ex);
        }
        return null;
    }

    private function drawFallbackText(
        dc as Graphics.Dc,
        cx as Float,
        cy as Float,
        radius as Float,
        centerDeg as Float,
        text as String,
        font as WatchUi.FontResource,
        color as Number
    ) as Void {
        var rad = Math.toRadians(centerDeg);
        var tx = (cx + radius * Math.cos(rad) + 0.5f).toNumber();
        var ty = (cy - radius * Math.sin(rad) + 0.5f).toNumber();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(tx, ty, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
