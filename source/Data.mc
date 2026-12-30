// Copyright (c) 2026 Aviamitech. All rights reserved.
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.Position;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

module Data {
    const TAGS = ["", "BAT", "STEP", "CAL", "HR", "ALT", "RISE", "SET", "TEMP", "",
        "FLR", "DIST", "BODY", "MSG", "WIND"];
    const CITY_TAGS = ["LDN", "NYC", "IND", "TYO", "UTC"];

    function tag(type) {
        return type == 9 ? CITY_TAGS[Config.get("city")] : TAGS[type];
    }

    function value(type) {
        var settings = System.getDeviceSettings();
        var monitor = ActivityMonitor.getInfo();
        var result = null;

        if (type == 1) {
            result = System.getSystemStats().battery.format("%d") + "%";
        } else if (type == 2) {
            result = monitor.steps;
        } else if (type == 3) {
            result = monitor.calories;
        } else if (type == 4) {
            var activity = Activity.getActivityInfo();
            result = activity == null ? null : activity.currentHeartRate;
        } else if (type == 5) {
            var activity = Activity.getActivityInfo();
            if (activity != null && activity.altitude != null) {
                var feet = settings.elevationUnits == System.UNIT_STATUTE;
                result = (activity.altitude * (feet ? 3.28084 : 1.0)).format("%d");
            }
        } else if (type == 6 || type == 7) {
            result = sunTime(type == 6);
        } else if (type == 8) {
            var weather = Weather.getCurrentConditions();
            if (weather != null && weather.temperature != null) {
                result = temperature(weather.temperature) + "°";
            }
        } else if (type == 9) {
            result = cityTime();
        } else if (type == 10) {
            result = monitor.floorsClimbed;
        } else if (type == 11) {
            if (monitor.distance != null) {
                var miles = settings.distanceUnits == System.UNIT_STATUTE;
                result = (monitor.distance / (miles ? 160934.4 : 100000.0)).format("%.1f");
            }
        } else if (type == 12) {
            result = bodyBattery();
        } else if (type == 13) {
            result = settings.notificationCount;
        } else if (type == 14) {
            var weather = Weather.getCurrentConditions();
            if (weather != null && weather.windSpeed != null) {
                // windSpeed is in metres per second
                var miles = settings.distanceUnits == System.UNIT_STATUTE;
                result = (weather.windSpeed * (miles ? 2.23694 : 3.6)).format("%.0f")
                    + (miles ? "mph" : "kmh");
            }
        }
        return result == null ? "--" : result.toString();
    }

    // Fraction of goal, or of the day for the second city; others show as full
    function progress(type) {
        var monitor = ActivityMonitor.getInfo();
        var done = null;
        var goal = 100.0;
        if (type == 1) {
            done = System.getSystemStats().battery;
        } else if (type == 2) {
            done = monitor.steps;
            goal = monitor.stepGoal;
        } else if (type == 9) {
            var info = cityInfo();
            done = info.hour * 60 + info.min;
            goal = 1440;
        } else if (type == 10) {
            done = monitor.floorsClimbed;
            goal = monitor.floorsClimbedGoal;
        } else if (type == 12) {
            done = bodyBattery();
        }
        if (done == null || goal == null || goal == 0) {
            return 1.0;
        }
        var fraction = done.toFloat() / goal;
        return fraction > 1.0 ? 1.0 : fraction;
    }

    function bodyBattery() {
        var sample = SensorHistory.getBodyBatteryHistory({:period => 1}).next();
        return (sample == null || sample.data == null) ? null : sample.data.toNumber();
    }

    function clockText(hour, minute) {
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%d") + ":" + minute.format("%02d");
    }

    function sunTime(rising) {
        var weather = Weather.getCurrentConditions();
        if (weather == null || weather.observationLocationPosition == null) {
            return null;
        }
        var place = weather.observationLocationPosition;
        var moment = rising ? Weather.getSunrise(place, Time.now()) : Weather.getSunset(place, Time.now());
        if (moment == null) {
            return null;
        }
        var info = Gregorian.info(moment, Time.FORMAT_SHORT);
        return clockText(info.hour, info.min);
    }

    // Celsius in, the watch's unit out
    function temperature(celsius) {
        if (celsius == null) {
            return "--";
        }
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            celsius = celsius * 9.0 / 5.0 + 32;
        }
        return celsius.format("%d");
    }

    function todayCondition() {
        var weather = Weather.getCurrentConditions();
        return weather == null ? null : weather.condition;
    }

    // Forecasts for the days after today
    function nextDays(count) {
        var result = [];
        var forecast = Weather.getDailyForecast();
        if (forecast == null) {
            return result;
        }
        // Noon cut-off tolerates entries stamped at local or UTC midnight
        var cutoff = Time.today().value() + 43200;
        for (var i = 0; i < forecast.size() && result.size() < count; i++) {
            var time = forecast[i].forecastTime;
            if (time != null && time.value() > cutoff) {
                result.add(forecast[i]);
            }
        }
        return result;
    }

    function dayName(moment) {
        var shifted = moment.add(new Time.Duration(28800));
        return Gregorian.info(shifted, Time.FORMAT_MEDIUM).day_of_week.toUpper();
    }

    enum { SUN, CLOUD, RAIN, SNOW }

    function weatherKind(condition) {
        if ([Weather.CONDITION_CLEAR, Weather.CONDITION_MOSTLY_CLEAR,
                Weather.CONDITION_PARTLY_CLEAR, Weather.CONDITION_FAIR].indexOf(condition) >= 0) {
            return SUN;
        }
        if ([Weather.CONDITION_RAIN, Weather.CONDITION_LIGHT_RAIN, Weather.CONDITION_HEAVY_RAIN,
                Weather.CONDITION_SHOWERS, Weather.CONDITION_LIGHT_SHOWERS,
                Weather.CONDITION_HEAVY_SHOWERS, Weather.CONDITION_SCATTERED_SHOWERS,
                Weather.CONDITION_CHANCE_OF_SHOWERS, Weather.CONDITION_DRIZZLE,
                Weather.CONDITION_THUNDERSTORMS, Weather.CONDITION_SCATTERED_THUNDERSTORMS,
                Weather.CONDITION_CHANCE_OF_THUNDERSTORMS,
                Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN,
                Weather.CONDITION_UNKNOWN_PRECIPITATION].indexOf(condition) >= 0) {
            return RAIN;
        }
        if ([Weather.CONDITION_SNOW, Weather.CONDITION_LIGHT_SNOW, Weather.CONDITION_HEAVY_SNOW,
                Weather.CONDITION_RAIN_SNOW, Weather.CONDITION_LIGHT_RAIN_SNOW,
                Weather.CONDITION_HEAVY_RAIN_SNOW, Weather.CONDITION_WINTRY_MIX,
                Weather.CONDITION_CHANCE_OF_SNOW, Weather.CONDITION_CHANCE_OF_RAIN_SNOW,
                Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW,
                Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW, Weather.CONDITION_FLURRIES,
                Weather.CONDITION_FREEZING_RAIN, Weather.CONDITION_SLEET,
                Weather.CONDITION_ICE_SNOW, Weather.CONDITION_ICE,
                Weather.CONDITION_HAIL].indexOf(condition) >= 0) {
            return SNOW;
        }
        return CLOUD;
    }

    function cityTime() {
        var info = cityInfo();
        var suffix = System.getDeviceSettings().is24Hour ? "" : (info.hour < 12 ? "AM" : "PM");
        return clockText(info.hour, info.min) + suffix;
    }

    function cityInfo() {
        var city = Config.get("city");
        var now = Time.now();
        var offset = 0;
        if (city == 0) {
            offset = zoneOffset(51.51, -0.13, now);
        } else if (city == 1) {
            offset = zoneOffset(40.71, -74.01, now);
        } else if (city == 2) {
            offset = 19800;
        } else if (city == 3) {
            offset = 32400;
        }
        return Gregorian.utcInfo(now.add(new Time.Duration(offset)), Time.FORMAT_SHORT);
    }

    // Includes daylight saving for the location
    function zoneOffset(latitude, longitude, now) {
        var place = new Position.Location(
            {:latitude => latitude, :longitude => longitude, :format => :degrees});
        return Gregorian.localMoment(place, now).getOffset();
    }
}
