import QtQuick
import QtTest
import "../modules/bar/features/upchecker"

TestCase {
    name: "UpcheckerVersions"

    UpcheckerVersions {
        id: versions
    }

    function test_change_size() {
        compare(versions.changeSize("1.5.2-17", "1.5.2-18"), "rebuild");
        compare(versions.changeSize("0.3.2-3", "0.3.3-1"), "new");
        compare(versions.changeSize("6.11.1-1", "7.0.0-1"), "big");
        // The epoch says how pacman orders versions; it is not part of the release.
        compare(versions.changeSize("1:2.0-1", "1:2.0-2"), "rebuild");
        compare(versions.changeSize("7.3.9.arch1-1", "7.4.1.arch1-1"), "new");
    }

    function test_sorted_puts_big_first_and_keeps_source_index() {
        const list = versions.sorted([
            { name: "b", oldVer: "1.0-1", newVer: "1.0-2" },
            { name: "a", oldVer: "1.0-1", newVer: "2.0-1" },
            { name: "c", oldVer: "1.0-1", newVer: "1.1-1" }
        ]);

        compare(list.map(update => update.name).join(","), "a,c,b");
        compare(list[0].sourceIndex, 1);
        compare(list[0].size, "big");
    }

    function test_common_prefix_backs_up_to_a_number_start() {
        compare(versions.commonPrefix("0.3.2-3", "0.3.3-1"), 4);
        compare(versions.commonPrefix("1.5.2-17", "1.5.2-18"), 6);
        compare(versions.commonPrefix("1.0", "2.0"), 0);
    }

    function test_restart_first_then_size_then_natural_name() {
        const list = versions.sorted([
            { name: "pkg-11", oldVer: "1.0-1", newVer: "2.0-1" },
            { name: "pkg-2", oldVer: "1.0-1", newVer: "2.0-1" },
            { name: "hyprland", oldVer: "1.0-1", newVer: "1.0-2" },
            { name: "linux", oldVer: "7.3-1", newVer: "7.4-1" }
        ], "systemd", "hyprland");

        compare(list.map(update => update.name).join(","), "linux,hyprland,pkg-2,pkg-11");
        compare(list[0].restart, "reboot");
        compare(list[1].restart, "session");
        compare(list[2].restart, "");
    }

    function test_size_counts() {
        const counts = versions.sizeCounts([
            { oldVer: "1.0-1", newVer: "2.0-1" },
            { oldVer: "1.0-1", newVer: "1.1-1" },
            { oldVer: "1.0-1", newVer: "1.0-2" },
            { oldVer: "1.0-1", newVer: "1.0-3" }
        ]);

        compare(counts.big, 1);
        compare(counts.new, 1);
        compare(counts.rebuild, 2);
    }

    function test_afterwards_names_three_at_most() {
        const many = ["linux", "systemd", "linux-firmware", "intel-ucode", "linux-lts"].map(name => ({ name: name }));

        compare(versions.afterwards(many, "systemd,linux-firmware,intel-ucode", ""), "Afterwards: a reboot (linux, systemd, linux-firmware and 2 more).");
    }

    function test_afterwards() {
        const lists = ["systemd,linux-firmware", "hyprland"];

        compare(versions.afterwards([{ name: "linux" }, { name: "vim" }], lists[0], lists[1]), "Afterwards: a reboot (linux).");
        compare(versions.afterwards([{ name: "hyprland" }], lists[0], lists[1]), "Afterwards: log out and back in (hyprland).");
        compare(versions.afterwards([{ name: "vim" }], lists[0], lists[1]), "Nothing to restart afterwards.");
        compare(versions.afterwards([], lists[0], lists[1]), "");
    }
}
