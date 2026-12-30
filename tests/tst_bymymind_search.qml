import QtQuick
import QtTest
import "../modules/bymymind"

TestCase {
    name: "ByMyMindSearch"

    ByMyMindSearch {
        id: search
    }

    function test_marks_go_around_tags_and_entities() {
        compare(search.mark("a <b>Borg</b> backup", "borg back"), "a <b><m>Borg</m></b><m> back</m>up");
        compare(search.mark("x &lt; y &amp; z", "< y"), "x <m>&lt; y</m> &amp; z");
        compare(search.mark("SELECT&nbsp;id", "select id"), "<m>SELECT&nbsp;id</m>");
    }

    function test_what_is_only_markup_is_not_found() {
        compare(search.mark("a &amp; <a href=\"map:/b.md\">c</a>", "amp"), "a &amp; <a href=\"map:/b.md\">c</a>");
        verify(!search.words("<a href=\"map:/b.md\">c</a>").includes("map"));
    }

    function test_capitals_and_accents_do_not_matter() {
        compare(search.mark("Żółty élan", "zolty"), "<m>Żółty</m> élan");
        compare(search.mark("Żółty élan", "Élan"), "Żółty <m>élan</m>");
    }

    function test_every_match_and_none() {
        compare(search.mark("aXaXa", "x"), "a<m>X</m>a<m>X</m>a");
        compare(search.mark("abc", ""), "abc");
        compare(search.mark("abc", "."), "abc");
    }

    function test_the_way_to_a_hit_glows() {
        const nodes = [-1, 0, 1, 1, 0].map(parent => ({ parent: parent }));
        const found = search.find(nodes, ["title", "topic", "borg", "x", "borg y"], "Borg");

        compare(found.hits, [2, 4]);
        compare(found.glow, [1, 1, 2, 0, 2]);
        compare(found.below, [2, 1, 0, 0, 0]);
        compare(search.nearest(found.hits, 3), 1);
        compare(search.nearest(found.hits, 5), 0);
        compare(search.find(nodes, ["", "", "", "", ""], " ").hits, []);
    }
}
