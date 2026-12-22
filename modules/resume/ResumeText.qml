import QtQuick

// The card's wording. No Quickshell in here, so qmltestrunner can load it:
// tests/tst_resume_text.qml.
QtObject {
    function ago(seconds) {
        const minutes = Math.floor(seconds / 60);

        if (minutes < 1)
            return "just now";
        if (minutes < 60)
            return minutes + " min ago";
        if (minutes < 24 * 60)
            return Math.floor(minutes / 60) + " h ago";

        const days = Math.floor(minutes / (24 * 60));
        return days === 1 ? "yesterday" : days + " days ago";
    }

    // How long a break was: "47 min", "1 h 12 min", "3 days".
    function duration(seconds) {
        const minutes = Math.round(seconds / 60);

        if (minutes < 60)
            return minutes + " min";
        if (minutes < 24 * 60)
            return Math.floor(minutes / 60) + " h" + (minutes % 60 > 0 ? " " + minutes % 60 + " min" : "");

        const days = Math.round(minutes / (24 * 60));
        return days === 1 ? "a day" : days + " days";
    }

    // [{ icon, text, tone: "" | "dim" | "waiting" | "error" }], what to do next first.
    function lines(project, now) {
        const found = [];
        const quest = project.quest;

        for (const session of project.sessions) {
            const name = session.name.length > 0 ? " · " + session.name : "";

            if (session.status === "busy")
                found.push({ icon: "󰚩", text: "Claude is working" + name, tone: "dim" });
            else
                found.push({ icon: "󰚩", text: "Claude waits for you, " + ago(now - session.since) + name, tone: "waiting" });
        }

        if (quest)
            found.push({ icon: "󰓾", text: quest.title + (quest.step.length > 0 ? ": " + quest.step : "") + (quest.status === "blocked" ? " (blocked)" : ""), tone: quest.status === "blocked" ? "error" : "" });

        if (project.changedCount > 0) {
            const more = project.changedCount - project.changed.length;
            const names = project.changed.map(path => path.replace(/\/$/, "").split("/").pop()).join(", ");

            found.push({ icon: "󰏫", text: project.changedCount + " uncommitted: " + names + (more > 0 ? " +" + more : ""), tone: "" });
        }

        if (project.ahead > 0)
            found.push({ icon: "󰶣", text: project.ahead + (project.ahead === 1 ? " commit" : " commits") + " not pushed", tone: "dim" });
        if (project.commit.length > 0)
            found.push({ icon: "󰜘", text: project.commit + ", " + ago(now - project.committedAt), tone: "dim" });
        return found;
    }
}
