import QtQuick
import QtTest
import "../modules/dashboard/features/weather"

TestCase {
    name: "WeatherSky"

    WeatherSky {
        id: sky
    }

    readonly property real deg: 180 / Math.PI

    // Luxembourg, 49.61 N 6.13 E. Solar noon is about 13:35 CEST in June, 12:35 CET in winter.
    function test_sun_at_summer_noon_is_high_and_south() {
        const sun = sky.sun(new Date("2026-06-21T11:35:00Z"), 49.61, 6.13);
        fuzzyCompare(sun.altitude * deg, 63.8, 1);
        fuzzyCompare(sun.azimuth * deg, 0, 3);
    }

    function test_sun_at_winter_noon_is_low() {
        const sun = sky.sun(new Date("2026-12-21T11:35:00Z"), 49.61, 6.13);
        fuzzyCompare(sun.altitude * deg, 17, 1);
    }

    function test_sun_is_down_at_midnight_and_rises_in_the_east() {
        verify(sky.sun(new Date("2026-12-21T23:00:00Z"), 49.61, 6.13).altitude < 0);
        // Mid morning: east of south means a negative azimuth.
        verify(sky.sun(new Date("2026-12-21T09:00:00Z"), 49.61, 6.13).azimuth < 0);
    }

    // 2026-03-03 was a full moon (11:38 UTC), 2026-03-19 a new moon (01:23 UTC).
    function test_moon_phase() {
        const full = sky.moonLight(new Date("2026-03-03T11:38:00Z"));
        fuzzyCompare(full.fraction, 1, 0.02);
        fuzzyCompare(full.phase, 0.5, 0.02);
        compare(sky.phaseName(full.phase), "full moon");

        const fresh = sky.moonLight(new Date("2026-03-19T01:23:00Z"));
        verify(fresh.fraction < 0.02);
        compare(sky.phaseName(fresh.phase), "new moon");
    }

    function test_moon_altitude_is_an_angle() {
        const moon = sky.moon(new Date("2026-12-22T12:00:00Z"), 49.61, 6.13);
        verify(Math.abs(moon.altitude) <= Math.PI / 2);
        verify(Math.abs(moon.azimuth) <= Math.PI);
    }
}
