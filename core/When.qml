pragma Singleton
import QtQuick

// How dates and times are written, everywhere in the shell. The user picks it in Settings, Date and time;
// "auto" goes by the language: year first in Hungarian, month first in English.
QtObject {
    id: root
    readonly property bool half: Prefs.o.hour12
    readonly property string order: Prefs.o.dateOrder !== "auto" ? Prefs.o.dateOrder : (Tr.en ? "mdy" : "ymd")

    // --- Time ---
    function sign(h) { return half ? (h < 12 ? Tr.locale.amText : Tr.locale.pmText) : ""; }       // de., du., AM, PM
    function digits(h, m) { return (half ? String(h % 12 || 12) : String(h).padStart(2, "0")) + ":" + String(m).padStart(2, "0"); }
    function write(h, m) { return !half ? digits(h, m) : (Tr.en ? digits(h, m) + " " + sign(h) : sign(h) + " " + digits(h, m)); }
    function time(d) { return write(d.getHours(), d.getMinutes()); }
    function minutes(n) { n = Math.round(n) % 1440; return write(Math.floor(n / 60), n % 60); }     // counted from midnight

    // --- Date ---
    readonly property string numbers: order === "ymd" ? (Tr.en ? "yyyy-MM-dd" : "yyyy. MM. dd.") : order === "dmy" ? (Tr.en ? "dd/MM/yyyy" : "dd.MM.yyyy") : "MM/dd/yyyy"
    // names: months by name; year: with the year; small: names cut short
    function dayFormat(names, year, small) {
        if (!names) return year ? numbers : numbers.replace(/^yyyy(\. |-)/, "").replace(/[\/.]yyyy$/, "");
        const m = small ? "MMM" : "MMMM";
        if (Tr.en) return order === "ymd" ? (year ? "yyyy " : "") + m + " d" : order === "dmy" ? "d " + m + (year ? " yyyy" : "") : m + " d" + (year ? ", yyyy" : "");
        return order === "ymd" ? (year ? "yyyy. " : "") + m + " d." : order === "dmy" ? "d. " + m + (year ? " yyyy" : "") : m + " d." + (year ? ", yyyy" : "");
    }
    function compose(d, year, small, smallWeek) {
        const day = Tr.locale.toString(d, dayFormat(Prefs.o.dateNames, year, small));
        if (!Prefs.o.dateDay) return day;
        const week = Tr.locale.toString(d, smallWeek ? "ddd" : "dddd");
        return order === "ymd" ? day + ", " + week : week + ", " + day;      // where the year leads, the weekday closes
    }
    function date(d) { return compose(d, true, false, false); }    // 2026. december 30., szerda
    function dayOnly(d) { return compose(d, false, false, false); } // december 30., szerda
    function brief(d) { return compose(d, false, true, true); }    // dec. 30., Sze
    function compact(d) { return compose(d, true, true, false); }  // 2026. dec. 30., szerda
    function plain(d) { return Tr.locale.toString(d, numbers); }  // 2026. 12. 30.
    function month(d) { return Tr.locale.toString(d, order === "ymd" && !Tr.en ? "yyyy. MMMM" : order === "ymd" ? "yyyy MMMM" : "MMMM yyyy"); }
}
