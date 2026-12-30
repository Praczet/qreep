import QtQuick
import QtTest
import "../modules/record"

TestCase {
    name: "RecordAudio"

    RecordAudio {
        id: audio
    }

    function test_space_goes_round() {
        compare(audio.next("off"), "desktop");
        compare(audio.next("desktop"), "mic");
        compare(audio.next("mic"), "off");
    }

    function test_the_old_switch_meant_the_microphone() {
        compare(audio.normalize("on"), "mic");
        compare(audio.stored({ audioEnabled: true }), "mic");
        compare(audio.stored({ audioEnabled: false }), "off");
        compare(audio.stored({ audio: "desktop", audioEnabled: false }), "desktop");
    }

    // Never the microphone by accident.
    function test_nonsense_is_silent() {
        compare(audio.normalize("loud"), "off");
        compare(audio.normalize(undefined), "off");
        compare(audio.argument("loud"), "");
    }

    function test_what_the_recorder_gets() {
        compare(audio.argument("off"), "");
        compare(audio.argument("desktop"), "--audio=@DEFAULT_MONITOR@");
        compare(audio.argument("mic"), "--audio=@DEFAULT_SOURCE@");
    }
}
