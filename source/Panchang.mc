// Copyright (c) 2026 Aviamitech. All rights reserved.
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Weather;

// Hindu lunar date with North Indian (purnimanta) month names
module Panchang {
    const MONTHS = ["CHAITRA", "VAISHAKHA", "JYESHTHA", "ASHADHA", "SHRAVANA", "BHADRA",
        "ASHWIN", "KARTIK", "MARGASHIRSHA", "PAUSHA", "MAGHA", "PHALGUNA"];
    // Average degrees the moon gains on the sun per day
    const MOON_GAIN = 12.1907d;
    // Moon longitude terms (Meeus): degrees, then multiples of D, M, M', F
    const MOON_TERMS = [
        [6.288774d, 0, 0, 1, 0], [1.274027d, 2, 0, -1, 0], [0.658314d, 2, 0, 0, 0],
        [0.213618d, 0, 0, 2, 0], [-0.185116d, 0, 1, 0, 0], [-0.114332d, 0, 0, 0, 2],
        [0.058793d, 2, 0, -2, 0], [0.057066d, 2, -1, -1, 0], [0.053322d, 2, 0, 1, 0],
        [0.045758d, 2, -1, 0, 0], [-0.040923d, 0, 1, -1, 0], [-0.034720d, 1, 0, 0, 0],
        [-0.030383d, 0, 1, 1, 0], [0.015327d, 2, 0, 0, -2], [-0.012528d, 0, 0, 1, 2],
        [0.010980d, 0, 0, 1, -2], [0.010675d, 4, 0, -1, 0], [0.010034d, 0, 0, 3, 0],
        [0.008548d, 4, 0, -2, 0], [-0.007888d, 2, 1, -1, 0], [-0.006766d, 2, 1, 0, 0],
        [-0.005163d, 1, 0, -1, 0]] as Array<Array>;

    var _cacheKey = null;
    var _cached as Array = [];

    // Month name and day for today, worked out once a day to save battery
    function today() as Array {
        var midnight = Time.today();
        var weather = Weather.getCurrentConditions();
        var place = weather == null ? null : weather.observationLocationPosition;
        var key = midnight.value() + (place == null ? 0 : 1);
        if (_cacheKey == null || _cacheKey != key) {
            var sunrise = place == null ? null
                : Weather.getSunrise(place, midnight.add(new Time.Duration(43200)));
            if (sunrise == null) {
                sunrise = midnight.add(new Time.Duration(21600));
            }
            _cached = dateAt(sunrise.value());
            _cacheKey = key;
        }
        return _cached;
    }

    // Lunar day in force at the given time, as [month name, lunar day 1-30]
    function dateAt(seconds) as Array {
        // Days since J2000; 69 s converts clock time to astronomical time
        var t = (seconds.toDouble() + 69.0d) / 86400.0d - 10957.5d;
        var angle = elongation(t);
        var day = (angle / 12.0d).toNumber() + 1;

        var start = newMoonNear(t - angle / MOON_GAIN);
        var sign = sunSign(start);
        // An extra (adhik) month is one in which the sun stays in the same sign
        var extra = sign == sunSign(newMoonNear(start + 29.53d));
        var month = sign + 1;
        if (day > 15 && !extra) {
            month++;
        }
        return [(extra ? "ADHIK " : "") + MONTHS[month % 12], day];
    }

    function dayText(day) {
        if (day == 15) {
            return "PURNIMA";
        }
        if (day == 30) {
            return "AMAVASYA";
        }
        return shortDayText(day);
    }

    function shortDayText(day) {
        return day > 15 ? "K" + (day - 15) : "S" + day;
    }

    function wrap(degrees) {
        var result = degrees - 360.0d * (degrees / 360.0d).toNumber();
        return result < 0 ? result + 360.0d : result;
    }

    function sine(degrees) {
        return Math.sin(wrap(degrees) * 0.017453292519943295d);
    }

    function sunLongitude(t) {
        var c = t / 36525.0d;
        var m = 357.5291092d + 35999.0502909d * c;
        return 280.46646d + 36000.76983d * c - 0.00569d
            + 1.914602d * sine(m) + 0.019993d * sine(2 * m);
    }

    // Degrees the moon is ahead of the sun
    function elongation(t) {
        var c = t / 36525.0d;
        var d = 297.8501921d + 445267.1114034d * c;
        var m = 357.5291092d + 35999.0502909d * c;
        var n = 134.9633964d + 477198.8675055d * c;
        var f = 93.2720950d + 483202.0175233d * c;
        var moon = 218.3164477d + 481267.88123421d * c;
        for (var i = 0; i < MOON_TERMS.size(); i++) {
            var term = MOON_TERMS[i];
            moon += term[0] * sine(term[1] * d + term[2] * m + term[3] * n + term[4] * f);
        }
        return wrap(moon - sunLongitude(t));
    }

    function newMoonNear(t) {
        for (var i = 0; i < 4; i++) {
            var angle = elongation(t);
            if (angle > 180) {
                angle -= 360.0d;
            }
            t -= angle / MOON_GAIN;
        }
        return t;
    }

    // Zodiac sign 0-11 of the sun, using the Lahiri offset
    function sunSign(t) {
        var offset = 23.857d + 0.013969d * t / 365.25d;
        return (wrap(sunLongitude(t) - offset) / 30.0d).toNumber();
    }
}
