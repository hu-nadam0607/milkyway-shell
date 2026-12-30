import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Weather from Open-Meteo for the place set in Settings. Used by the island and the lock screen.
Scope {
    id: wt

    property bool active: false

    readonly property string city: Prefs.o.city
    readonly property string url: "https://api.open-meteo.com/v1/forecast?latitude=" + Prefs.o.lat.toFixed(4) + "&longitude=" + Prefs.o.lon.toFixed(4)
        + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m,wind_gusts_10m"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
        + "&timezone=auto&forecast_days=5"

    property var cur: null
    property var days: []
    property var sun: null                // { rise, down }: today's daylight as parts of the day, in the time of the place
    property real utcOffset: 0
    property string error: ""
    property real fetchedAt: 0

    readonly property bool night: cur !== null && cur.is_day === 0
    readonly property string fx: cur ? fxFor(cur.weather_code, cur.wind_speed_10m, cur.wind_gusts_10m) : "cloudy"

    function fxFor(code, wind, gust) {
        if (code >= 95) return "thunder";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snow";
        if (code >= 51 && code <= 57) return "drizzle";
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return "rain";
        if (code === 45 || code === 48) return "fog";
        // WMO codes don't cover wind, so we go by the speed
        if (wind >= 30 || gust >= 50) return "wind";
        if (code === 3) return "cloudy";
        if (code === 2) return "partly";
        return "sun";
    }

    // Time of day at the place, 0..1
    function dayPart() { return ((Date.now() / 1000 + utcOffset) % 86400) / 86400; }
    function partOf(iso) { const m = /T(\d+):(\d+)/.exec(iso || ""); return m ? (Number(m[1]) * 60 + Number(m[2])) / 1440 : -1; }

    function clock(part) { return When.minutes(part * 1440); }

    // Temperatures of the five days share one scale, 0..1
    readonly property real coldest: Math.min(...days.map(d => d.lo))
    readonly property real warmest: Math.max(...days.map(d => d.hi))
    function at(v) { return warmest > coldest ? (v - coldest) / (warmest - coldest) : 0.5; }

    function label(code) {
        var m = { 0: Tr.t("Clear"), 1: Tr.t("Mostly clear"), 2: Tr.t("Partly cloudy"), 3: Tr.t("Overcast"), 45: Tr.t("Fog"), 48: Tr.t("Freezing fog"),
            51: Tr.t("Light drizzle"), 53: Tr.t("Drizzle"), 55: Tr.t("Heavy drizzle"), 56: Tr.t("Freezing drizzle"), 57: Tr.t("Heavy freezing drizzle"),
            61: Tr.t("Light rain"), 63: Tr.t("Rain"), 65: Tr.t("Heavy rain"), 66: Tr.t("Freezing rain"), 67: Tr.t("Heavy freezing rain"),
            71: Tr.t("Light snow"), 73: Tr.t("Snow"), 75: Tr.t("Heavy snow"), 77: Tr.t("Snow grains"),
            80: Tr.t("Light showers"), 81: Tr.t("Showers"), 82: Tr.t("Violent showers"), 85: Tr.t("Snow showers"), 86: Tr.t("Heavy snow showers"),
            95: Tr.t("Thunderstorm"), 96: Tr.t("Thunderstorm with hail"), 99: Tr.t("Severe thunderstorm with hail") };
        return m[code] !== undefined ? m[code] : Tr.t("Unknown");
    }

    function icon(f, isNight) {
        var c = { sun: isNight ? 0xF0594 : 0xF0599, partly: 0xF0595, cloudy: 0xF0590, fog: 0xF0591, drizzle: 0xF0597,
            rain: 0xF0596, thunder: 0xF0593, wind: 0xF059D, snow: 0xF0598 }[f] || 0xF0590;
        return String.fromCodePoint(c);
    }

    function dayName(iso, i) {
        if (i === 0) return Tr.t("Today");
        var d = iso.split("-");
        return [Tr.t("Sun"), Tr.t("Mon"), Tr.t("Tue"), Tr.t("Wed"), Tr.t("Thu"), Tr.t("Fri"), Tr.t("Sat")][new Date(Number(d[0]), Number(d[1]) - 1, Number(d[2])).getDay()];
    }

    Connections { target: Tr; function onWordsChanged() { wt.days = wt.days.map((d, i) => Object.assign({}, d, { name: wt.dayName(d.iso, i) })); } }

    function refresh(force) {
        if (proc.running) return;
        if (!force && Date.now() - fetchedAt < 600000) return;
        proc.running = true;
    }
    // New place: drop the old data, and fetch right away if someone is looking
    onUrlChanged: { proc.running = false; cur = null; days = []; sun = null; fetchedAt = 0; moved.restart(); }
    Timer { id: moved; interval: 150; onTriggered: if (wt.active) wt.refresh(true) }

    onActiveChanged: if (active) refresh(false)
    Component.onCompleted: if (active) refresh(false)

    Timer { interval: 60000; repeat: true; running: wt.active; onTriggered: wt.refresh(false) }

    Process {
        id: proc
        command: ["curl", "-sSf", "--max-time", "12", wt.url]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(this.text);
                    var out = [];
                    for (var i = 0; i < d.daily.time.length; i++) out.push({
                        iso: d.daily.time[i], name: wt.dayName(d.daily.time[i], i), code: d.daily.weather_code[i],
                        hi: Math.round(d.daily.temperature_2m_max[i]), lo: Math.round(d.daily.temperature_2m_min[i]),
                        rain: d.daily.precipitation_probability_max[i]
                    });
                    const up = wt.partOf(d.daily.sunrise[0]), down = wt.partOf(d.daily.sunset[0]);
                    wt.sun = up >= 0 && down > up ? { rise: up, down: down } : null;       // none in polar day and night
                    wt.utcOffset = d.utc_offset_seconds || 0;
                    wt.cur = d.current;
                    wt.days = out;
                    wt.fetchedAt = Date.now();
                    wt.error = "";
                } catch (e) {
                    wt.error = Tr.t("Could not refresh – click to try again");
                }
            }
        }
    }
}
