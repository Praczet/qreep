import QtQuick
import QtTest
import "../modules/timer"

TestCase {
    name: "TimerText"

    TimerText {
        id: timerText
    }

    function test_durations_data() {
        return [
            { tag: "bare number is minutes", input: "25", seconds: 1500 },
            { tag: "minutes", input: "25m", seconds: 1500 },
            { tag: "mixed", input: "1h30m", seconds: 5400 },
            { tag: "seconds", input: "45s", seconds: 45 },
            { tag: "spaces and capitals", input: " 1H 5M ", seconds: 3900 },
            { tag: "empty", input: "", seconds: -1 },
            { tag: "word", input: "tea", seconds: -1 },
            { tag: "trailing rubbish", input: "5mx", seconds: -1 },
            { tag: "leading rubbish", input: "x5m", seconds: -1 }
        ];
    }

    function test_durations(data) {
        compare(timerText.parseDuration(data.input), data.seconds);
    }

    function test_finish_time_is_always_ahead_and_within_a_day() {
        for (const input of ["00:00", "9:05", "15:03", "23:59"]) {
            const ahead = timerText.parseFinishAt(input) - Date.now();
            verify(ahead > 0, input);
            // 25 h: a day with a clock change can be that long.
            verify(ahead <= 25 * 3600 * 1000, input);
        }
    }

    function test_bad_finish_times_are_refused() {
        for (const input of ["24:00", "12:60", "12", "12:5", "noon", ""])
            compare(timerText.parseFinishAt(input), -1, input);
    }

    function test_format() {
        compare(timerText.formatSeconds(0), "00:00");
        compare(timerText.formatSeconds(65), "01:05");
        compare(timerText.formatSeconds(3661.9), "01:01:01");
        compare(timerText.formatSeconds(-5), "00:00");
    }
}
