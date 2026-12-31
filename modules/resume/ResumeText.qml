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

    readonly property var months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    readonly property var weekdays: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    // A todo's own date: "today 09:00", "since Monday", "due tomorrow", "was due 5 Oct".
    // days counts from today (a Date), and only the near ones get a weekday.
    function due(item, today) {
        const day = new Date(today.getFullYear(), today.getMonth(), today.getDate() + item.days);
        const time = item.time.length > 0 ? " " + item.time : "";
        let name = Math.abs(item.days) < 7 ? weekdays[day.getDay()] : day.getDate() + " " + months[day.getMonth()];

        if (item.days === 0)
            name = "today";
        else if (item.days === 1)
            name = "tomorrow";
        else if (item.days === -1)
            name = "yesterday";

        if (item.kind === "deadline")
            return (item.days < 0 ? "was due " : "due ") + name + (item.days >= 0 ? time : "");
        return item.days < 0 ? "since " + name : name + time;
    }

    // "2 late, 1 for today"
    function dueSummary(items) {
        const late = items.filter(item => item.days < 0).length;
        const today = items.length - late;

        return [late > 0 ? late + " late" : "", today > 0 ? today + " for today" : ""].filter(part => part.length > 0).join(", ");
    }

    // A todo from resume.py as { head, body, text, file, where, tone }; text is head and body in one line.
    // where is its own date, else the journal's day or the page's name.
    function todo(item, today) {
        const head = item.title;
        const body = item.text;
        const day = /^journals\/\d{4}_(\d{2})_(\d{2})\.md$/.exec(item.reference);
        const page = day ? Number(day[2]) + " " + months[Number(day[1]) - 1] : item.reference.replace(/^.*\//, "").replace(/\.md$/, "").replace(/___/g, "/");

        return {
            head: head,
            body: body,
            text: head + (body.length > 0 ? ": " + body : ""),
            // The Markdown file it names; choosing the todo offers to open that.
            file: item.path ? item.path.replace(/^.*\//, "") : "",
            where: item.kind ? due(item, today) : page,
            tone: !item.kind || item.days > 0 ? "dim" : item.days < 0 ? "error" : "waiting"
        };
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
