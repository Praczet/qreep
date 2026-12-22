import QtQuick

// Where the sun and the moon are, and how much of the moon is lit. The formulas are
// the low-precision ones from Vladimir Agafonkin's suncalc (BSD-2), which are good to
// a fraction of a degree: plenty for a dot on a card.
//
// Angles come back in radians. Azimuth is measured from south, positive towards west
// (so east is -π/2), altitude from the horizon. No Quickshell imports, so qmltestrunner
// can load it: tests/tst_weather_sky.qml.
QtObject {
    id: rootWeatherSky

    readonly property real rad: Math.PI / 180
    readonly property real obliquity: rad * 23.4397

    function toDays(date) {
        return date.valueOf() / 86400000 - 0.5 + 2440588 - 2451545;
    }

    function rightAscension(l, b) {
        return Math.atan2(Math.sin(l) * Math.cos(obliquity) - Math.tan(b) * Math.sin(obliquity), Math.cos(l));
    }

    function declination(l, b) {
        return Math.asin(Math.sin(b) * Math.cos(obliquity) + Math.cos(b) * Math.sin(obliquity) * Math.sin(l));
    }

    function azimuth(hourAngle, phi, dec) {
        return Math.atan2(Math.sin(hourAngle), Math.cos(hourAngle) * Math.sin(phi) - Math.tan(dec) * Math.cos(phi));
    }

    function altitude(hourAngle, phi, dec) {
        return Math.asin(Math.sin(phi) * Math.sin(dec) + Math.cos(phi) * Math.cos(dec) * Math.cos(hourAngle));
    }

    function siderealTime(days, lw) {
        return rad * (280.16 + 360.9856235 * days) - lw;
    }

    function refraction(h) {
        const above = Math.max(0, h);
        return 0.0002967 / Math.tan(above + 0.00312536 / (above + 0.08901179));
    }

    function sunCoords(days) {
        const m = rad * (357.5291 + 0.98560028 * days);
        const centre = rad * (1.9148 * Math.sin(m) + 0.02 * Math.sin(2 * m) + 0.0003 * Math.sin(3 * m));
        const l = m + centre + rad * 102.9372 + Math.PI;

        return { dec: declination(l, 0), ra: rightAscension(l, 0) };
    }

    function moonCoords(days) {
        const l0 = rad * (218.316 + 13.176396 * days);
        const m = rad * (134.963 + 13.064993 * days);
        const f = rad * (93.272 + 13.22935 * days);
        const l = l0 + rad * 6.289 * Math.sin(m);
        const b = rad * 5.128 * Math.sin(f);

        return { ra: rightAscension(l, b), dec: declination(l, b), dist: 385001 - 20905 * Math.cos(m) };
    }

    // { azimuth, altitude }
    function sun(date, latitude, longitude) {
        const lw = rad * -longitude;
        const phi = rad * latitude;
        const days = toDays(date);
        const c = sunCoords(days);
        const h = siderealTime(days, lw) - c.ra;

        return { azimuth: azimuth(h, phi, c.dec), altitude: altitude(h, phi, c.dec) };
    }

    // { azimuth, altitude }, altitude with refraction.
    function moon(date, latitude, longitude) {
        const lw = rad * -longitude;
        const phi = rad * latitude;
        const days = toDays(date);
        const c = moonCoords(days);
        const h = siderealTime(days, lw) - c.ra;
        const alt = altitude(h, phi, c.dec);

        return { azimuth: azimuth(h, phi, c.dec), altitude: alt + refraction(alt) };
    }

    // { fraction: lit part 0..1, phase: 0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter }
    function moonLight(date) {
        const days = toDays(date);
        const s = sunCoords(days);
        const m = moonCoords(days);
        const sunDistance = 149598000;
        const phi = Math.acos(Math.sin(s.dec) * Math.sin(m.dec) + Math.cos(s.dec) * Math.cos(m.dec) * Math.cos(s.ra - m.ra));
        const inc = Math.atan2(sunDistance * Math.sin(phi), m.dist - sunDistance * Math.cos(phi));
        const angle = Math.atan2(Math.cos(s.dec) * Math.sin(s.ra - m.ra), Math.sin(s.dec) * Math.cos(m.dec) - Math.cos(s.dec) * Math.sin(m.dec) * Math.cos(s.ra - m.ra));

        return { fraction: (1 + Math.cos(inc)) / 2, phase: 0.5 + 0.5 * inc * (angle < 0 ? -1 : 1) / Math.PI };
    }

    function phaseName(phase) {
        const names = ["new moon", "waxing crescent", "first quarter", "waxing gibbous", "full moon", "waning gibbous", "last quarter", "waning crescent"];
        return names[Math.round(phase * 8) % 8];
    }
}
