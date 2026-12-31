pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // Small letters without accents, the way the words in emoji.tsv are written (dev/emoji.py)
    function fold(s) { return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
}
