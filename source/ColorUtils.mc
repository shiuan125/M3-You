import Toybox.Lang;

module ColorUtils {

    // Linearly interpolate between two 24-bit RGB colors (t in 0.0..1.0)
    function mix(c1 as Number, c2 as Number, t as Float) as Number {
        if (t <= 0.0f) {
            return c1;
        }
        if (t >= 1.0f) {
            return c2;
        }
        var r1 = (c1 >> 16) & 0xFF;
        var g1 = (c1 >> 8) & 0xFF;
        var b1 = c1 & 0xFF;

        var r2 = (c2 >> 16) & 0xFF;
        var g2 = (c2 >> 8) & 0xFF;
        var b2 = c2 & 0xFF;

        var r = (r1 + (r2 - r1) * t + 0.5f).toNumber();
        var g = (g1 + (g2 - g1) * t + 0.5f).toNumber();
        var b = (b1 + (b2 - b1) * t + 0.5f).toNumber();

        return ((r & 0xFF) << 16) | ((g & 0xFF) << 8) | (b & 0xFF);
    }

    // Create a dark Material 3 container surface tinted by the given color
    function containerDark(color as Number, strength as Float) as Number {
        var r = (color >> 16) & 0xFF;
        var g = (color >> 8) & 0xFF;
        var b = color & 0xFF;
        // Boost very dark colors slightly so the container remains visible on pure black AMOLED
        var lum = (r * 299 + g * 587 + b * 114) / 1000;
        if (lum < 45) {
            return (strength > 0.30f) ? 0x32323E : 0x22222A;
        }
        return mix(0x0A0A10, color, strength);
    }

}
