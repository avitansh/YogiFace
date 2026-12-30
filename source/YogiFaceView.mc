// Copyright (c) 2026 Aviamitech. All rights reserved.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// Positions are drawn for a 280 x 280 screen and scaled to the watch
class YogiFaceView extends WatchUi.WatchFace {
    const CENTER = 140;
    const MIDDLE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

    // Text sizes in pixels
    const TIME_SIZE = 80;
    const DATE_SIZE = 32;
    const DATA_SIZE = 25;
    const SMALL_SIZE = 20;
    const TAG_SIZE = 18;

    private var _asleep = false;
    private var _scale = 1.0;
    private var _timeFont;
    private var _dateFont;
    private var _dataFont;
    private var _smallFont;
    private var _tagFont;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc) {
        _scale = dc.getWidth() / 280.0;
        _timeFont = loadFont(TIME_SIZE, Graphics.FONT_NUMBER_HOT);
        _dateFont = loadFont(DATE_SIZE, Graphics.FONT_MEDIUM);
        _dataFont = loadFont(DATA_SIZE, Graphics.FONT_TINY);
        _smallFont = loadFont(SMALL_SIZE, Graphics.FONT_XTINY);
        _tagFont = loadFont(TAG_SIZE, Graphics.FONT_XTINY);
        // Widest date must fit inside the band
        if (dc.getTextWidthInPixels("WED 30, MAY 2026", _dateFont) > px(224)) {
            _dateFont = _dataFont;
        }
    }

    // fenix 6 has no resizable fonts, so it uses the built-in ones
    private function loadFont(size, fallback) {
        if (Graphics has :getVectorFont) {
            var font = Graphics.getVectorFont({:face => "RobotoCondensedBold", :size => px(size)});
            if (font != null) {
                return font;
            }
        }
        return fallback;
    }

    private function px(value) {
        return (value * _scale + 0.5).toNumber();
    }

    function onEnterSleep() {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() {
        _asleep = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        dc.setAntiAlias(true);
        drawBackground(dc);

        drawTop(dc);
        drawStacked(dc, px(64), px(56), "s1");
        drawStacked(dc, px(115), px(56), "s2");
        drawStacked(dc, px(165), px(56), "s3");
        drawStacked(dc, px(216), px(56), "s8");
        drawDate(dc);
        var accent = Config.COLORS[Config.get("color")];
        drawTime(dc, accent);
        drawForecast(dc, accent);
        drawCircleField(dc, 80, 233, "s4");
        drawBoxed(dc, 148, 221, 37, "s5");
        drawBoxed(dc, 219, 221, 30, "s9");
        drawBoxed(dc, 166, 247, 52, "s6");
    }

    private function drawBackground(dc) {
        dc.setColor(Config.background("topBg"), Config.background("midBg"));
        dc.clear();
        dc.fillRectangle(0, 0, dc.getWidth(), px(76));
        dc.setColor(Config.background("botBg"), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, px(206), dc.getWidth(), dc.getHeight() - px(206));
    }

    // Rectangle with cut corners; unlike the callers, this takes pixels
    private function drawOutline(dc, x, y, halfWidth, halfHeight) {
        var l = x - halfWidth;
        var r = x + halfWidth;
        var t = y - halfHeight;
        var b = y + halfHeight;
        var c = px(6);
        var points = [[l + c, t], [r - c, t], [r, t + c], [r, b - c],
            [r - c, b], [l + c, b], [l, b - c], [l, t + c]];
        for (var i = 0; i < points.size(); i++) {
            var next = points[(i + 1) % points.size()];
            dc.drawLine(points[i][0], points[i][1], next[0], next[1]);
        }
    }

    private function drawTop(dc) {
        var type = Config.get("s0");
        if (type == 0) {
            return;
        }
        var color = Config.colorOf("s0c");
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(px(84), px(11), px(196), px(11));
        dc.drawLine(px(196), px(11), px(182), px(35));
        dc.drawLine(px(182), px(35), px(98), px(35));
        dc.drawLine(px(98), px(35), px(84), px(11));
        drawInline(dc, CENTER, 23, type, color, 90);
    }

    // Gauge along the screen edge, filling clockwise between two angles
    private function drawEdgeArc(dc, from, to, type, color) {
        var center = dc.getWidth() / 2;
        var filled = ((from - to) * Data.progress(type)).toNumber();
        dc.setPenWidth(px(5));
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(center, center, px(136), Graphics.ARC_CLOCKWISE, from, to);
        if (filled > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(center, center, px(136), Graphics.ARC_CLOCKWISE, from, from - filled);
        }
    }

    private function drawBoxed(dc, x, y, halfWidth, key) {
        var type = Config.get(key);
        if (type == 0) {
            return;
        }
        var color = Config.colorOf(key + "c");
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        drawOutline(dc, px(x), px(y), px(halfWidth), px(12));
        drawInline(dc, x, y, type, color, halfWidth * 2 - 4);
    }

    private function drawForecast(dc, accent) {
        var days = Data.nextDays(3);
        if (days.size() == 0) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(px(CENTER), px(184), _tagFont, "NO FORECAST", MIDDLE);
            return;
        }
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var i = 1; i < days.size(); i++) {
            var divider = px(26 + i * 76);
            dc.drawLine(divider, px(169), divider, px(202));
        }
        for (var i = 0; i < days.size(); i++) {
            var x = px(64 + i * 76);
            var name = Data.dayName(days[i].forecastTime);
            var nameWidth = dc.getTextWidthInPixels(name, _tagFont);
            var left = x - (nameWidth + px(19)) / 2;
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(left, px(175), _tagFont, name, LEFT);
            var temps = Data.temperature(days[i].highTemperature) + "/"
                + Data.temperature(days[i].lowTemperature);
            dc.drawText(x, px(194), fitFont(dc, temps, px(70)), temps, MIDDLE);
            drawWeatherIcon(dc, left + nameWidth + px(12), px(175), days[i].condition);
        }
    }

    private function drawWeatherIcon(dc, x, y, condition) {
        var kind = Data.weatherKind(condition);
        if (kind == Data.SUN) {
            dc.setColor(0xFF5500, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, px(6));
            return;
        }
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - px(3), y - px(1), px(4));
        dc.fillCircle(x + px(2), y - px(3), px(5));
        dc.fillRectangle(x - px(6), y - px(1), px(13), px(4));
        if (kind == Data.RAIN) {
            dc.setColor(0x0000FF, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            for (var i = -1; i <= 1; i++) {
                var dropX = x + px(i * 4);
                dc.drawLine(dropX, y + px(4), dropX - px(2), y + px(8));
            }
        } else if (kind == Data.SNOW) {
            dc.setColor(0x0000FF, Graphics.COLOR_TRANSPARENT);
            for (var i = -1; i <= 1; i++) {
                dc.fillCircle(x + px(i * 4), y + px(6), px(1.5));
            }
        }
    }

    // Width of the picture shown in place of a label, or 0 for a text label
    private function iconWidth(type) {
        if (type == 1 || type == 6 || type == 7) {
            return px(24);
        }
        if (type == 14) {
            return px(20);
        }
        return (type == 8 && Data.todayCondition() != null) ? px(15) : 0;
    }

    private function drawTag(dc, x, y, type, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (iconWidth(type) == 0) {
            dc.drawText(x, y, _tagFont, Data.tag(type), MIDDLE);
        } else if (type == 1) {
            drawBattery(dc, x, y);
        } else if (type == 14) {
            drawWind(dc, x, y);
        } else if (type == 8) {
            drawWeatherIcon(dc, x, y, Data.todayCondition());
        } else {
            drawSunMove(dc, x, y, type == 6);
        }
    }

    // Half sun on the horizon with an arrow pointing up or down
    private function drawSunMove(dc, x, y, rising) {
        var horizon = y + px(5);
        var arrowX = x + px(8);
        var tip = rising ? y - px(6) : y + px(5);
        var tail = rising ? y + px(5) : y - px(6);
        var barb = rising ? tip + px(4) : tip - px(4);
        dc.setPenWidth(2);
        dc.drawLine(x - px(12), horizon, x + px(3), horizon);
        dc.drawLine(arrowX, tail, arrowX, tip);
        dc.drawLine(arrowX - px(4), barb, arrowX, tip);
        dc.drawLine(arrowX + px(4), barb, arrowX, tip);
        dc.setColor(0xFF5500, Graphics.COLOR_TRANSPARENT);
        dc.setClip(x - px(12), y - px(8), px(16), px(12));
        dc.fillCircle(x - px(4), horizon, px(6));
        dc.clearClip();
    }

    private function drawWind(dc, x, y) {
        dc.setPenWidth(2);
        var upper = y - px(1);
        var lower = y + px(3);
        dc.drawLine(x - px(9), upper, x + px(1), upper);
        dc.drawArc(x + px(1), upper - px(3), px(3), Graphics.ARC_COUNTER_CLOCKWISE, 270, 180);
        dc.drawLine(x - px(6), lower, x + px(6), lower);
        dc.drawArc(x + px(6), lower - px(3), px(3), Graphics.ARC_COUNTER_CLOCKWISE, 270, 180);
    }

    private function drawBattery(dc, x, y) {
        var width = px(21);
        var height = px(12);
        var left = x - px(12);
        var top = y - height / 2;
        dc.setPenWidth(1);
        dc.drawRectangle(left, top, width, height);
        dc.drawRectangle(left + 1, top + 1, width - 2, height - 2);
        dc.fillRectangle(left + width, y - px(3), px(3), px(6));
        var charge = (width - 6) * System.getSystemStats().battery / 100;
        dc.fillRectangle(left + 3, top + 3, charge.toNumber(), height - 6);
    }

    private function drawDate(dc) {
        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var text = Lang.format("$1$ $2$, ", [today.day_of_week.toUpper(), today.day]);
        var font = _dateFont;
        if (Config.CITIES[Config.get("city")].equals("India")) {
            var indian = Panchang.today();
            var start = text + indian[0] + " ";
            text = start + Panchang.dayText(indian[1]);
            if (dc.getTextWidthInPixels(text, _smallFont) > px(224)) {
                text = start + Panchang.shortDayText(indian[1]);
            }
            if (dc.getTextWidthInPixels(text, font) > px(224)) {
                font = fitFont(dc, text, px(224));
            }
        } else {
            text += today.month.toUpper() + " " + today.year;
        }
        dc.setColor(Config.colorOf("dateColor"), Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[px(14), px(78)], [px(266), px(78)], [px(254), px(108)], [px(26), px(108)]]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(CENTER), px(93), font, text, MIDDLE);
    }

    private function drawTime(dc, accent) {
        var clock = System.getClockTime();
        var time = Data.clockText(clock.hour, clock.min);
        var half = System.getDeviceSettings().is24Hour ? "" : (clock.hour < 12 ? "AM" : "PM");

        var boxed = Config.get("s7") != 0;
        var gap = px(6);
        var sideFont = _dataFont;
        // Built-in fonts can make the row too wide at 12:00
        if (boxed && px(60) + dc.getTextWidthInPixels("12:00", _timeFont)
                + dc.getTextWidthInPixels("PM", _dataFont) > dc.getWidth() - px(12)) {
            gap = px(3);
            sideFont = _smallFont;
        }
        var timeWidth = dc.getTextWidthInPixels(time, _timeFont);
        var sideWidth = dc.getTextWidthInPixels("PM", sideFont);
        var spotWidth = boxed ? px(48) + gap : 0;
        var start = px(CENTER) - (spotWidth + timeWidth + gap + sideWidth) / 2;
        var left = start + spotWidth;
        var side = left + timeWidth + gap;

        if (boxed) {
            drawEdgeArc(dc, 193, 167, Config.get("s7"), Config.colorOf("s7c"));
            drawStacked(dc, start + px(24), px(137), "s7");
        }
        dc.setColor(Config.colorOf("timeColor"), Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, px(137), _timeFont, time, LEFT);
        dc.drawText(side, px(124), sideFont, half, LEFT);
        if (!_asleep && Config.get("secs") == 0) {
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.drawText(side, px(150), sideFont, clock.sec.format("%02d"), LEFT);
        }
    }

    // Uses the smaller font when the value would not fit
    private function fitFont(dc, text, width) {
        return dc.getTextWidthInPixels(text, _dataFont) > width ? _smallFont : _dataFont;
    }

    private function drawInline(dc, x, y, type, color, maxWidth) {
        var value = Data.value(type);
        var tagWidth = iconWidth(type);
        if (tagWidth == 0) {
            tagWidth = dc.getTextWidthInPixels(Data.tag(type), _tagFont);
        }
        var font = fitFont(dc, value, px(maxWidth) - tagWidth - px(5));
        var left = px(x) - (tagWidth + px(5) + dc.getTextWidthInPixels(value, font)) / 2;
        drawTag(dc, left + tagWidth / 2, px(y), type, color);
        tagWidth += px(5);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + tagWidth, px(y), font, value, LEFT);
    }

    // Label over value, centred on a pixel position
    private function drawStacked(dc, x, y, key) {
        var type = Config.get(key);
        if (type == 0) {
            return;
        }
        var value = Data.value(type);
        var color = Config.colorOf(key + "c");
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        // The spot beside the time has an edge arc instead
        var besideTime = key.equals("s7");
        if (!besideTime) {
            drawOutline(dc, x, y, px(24), px(18));
        }
        var valueY = y + px(8);
        if (type == 9 && !System.getDeviceSettings().is24Hour) {
            // Too narrow for AM/PM after the time
            var split = value.length() - 2;
            var half = value.substring(split, split + 2);
            value = value.substring(0, split);
            if (besideTime) {
                valueY = y;
                dc.drawText(x, y - px(16), _tagFont, Data.tag(type), MIDDLE);
                dc.drawText(x, y + px(16), _tagFont, half, MIDDLE);
            } else {
                dc.drawText(x, y - px(9), _tagFont, Data.tag(type) + " " + half, MIDDLE);
            }
        } else {
            drawTag(dc, x, y - px(9), type, color);
        }
        var font = fitFont(dc, value, px(44));
        // Built-in fonts are too tall to sit under the label
        if (!(Graphics has :getVectorFont)) {
            font = _smallFont;
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, valueY, font, value, MIDDLE);
    }

    private function drawCircleField(dc, x, y, key) {
        var type = Config.get(key);
        if (type == 0) {
            return;
        }
        var accent = Config.colorOf(key + "c");
        var radius = px(27);
        var centerX = px(x);
        var centerY = px(y);
        dc.setPenWidth(px(5));
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(centerX, centerY, radius);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        var sweep = (Data.progress(type) * 360).toNumber();
        if (sweep >= 360) {
            dc.drawCircle(centerX, centerY, radius);
        } else if (sweep > 0) {
            dc.drawArc(centerX, centerY, radius, Graphics.ARC_CLOCKWISE, 90, (450 - sweep) % 360);
        }
        drawTag(dc, centerX, px(y - 11), type, accent);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        var value = Data.value(type);
        dc.drawText(centerX, px(y + 7), fitFont(dc, value, px(46)), value, MIDDLE);
    }
}
