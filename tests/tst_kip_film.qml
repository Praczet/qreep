import QtQuick
import QtTest
import "../modules/kip/KipFilm.js" as Film

TestCase {
    name: "KipFilm"

    readonly property var films: ["honey", "drop", "unfold", "fade"]

    function test_every_film_ends_in_the_same_open_card() {
        for (const film of films) {
            const end = Film.at(film, 1, 0.42);

            for (const part in end)
                fuzzyCompare(end[part], 1, 1e-9, film + " " + part);
        }
    }

    function test_every_film_starts_out_of_sight() {
        compare(Film.at("drop", 0, 0.42).pull, 0);
        compare(Film.at("drop", 0, 0.42).content, 0);
        compare(Film.at("honey", 0, 0.42).slide, 0);
        compare(Film.at("unfold", 0, 0.42).surface, 0);
        compare(Film.at("fade", 0, 0.42).surface, 0);
        for (const film of films)
            compare(Film.at(film, 0, 0.42).backdrop, 0);
    }

    function test_fade_moves_nothing() {
        const middle = Film.at("fade", 0.5, 0.42);

        compare(middle.header, 1);
        compare(middle.body, 1);
        compare(middle.widen, 1);
    }

    function test_drop_writes_only_on_a_wide_card() {
        for (let progress = 0; progress <= 1; progress += 0.01) {
            const now = Film.at("drop", progress, 0.42);

            verify(now.content === 0 || now.widen > 0.98);
        }
    }
}
