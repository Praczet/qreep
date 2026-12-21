import QtQuick

// /mox curation: the same shape as KipQreepCatalog, for Mox's `fovian` IPC
// target in Fovara (FoviaSprout). The live list still comes from
// `quickshell -c fovara ipc show`, so a new Mox command shows up under
// "Uncatalogued" until someone files it here.
//
// `closes: true` marks things you ask of Mox and then watch him do: KIP calls
// them detached and gets out of the way. Everything else waits and shows what
// Mox answered.
QtObject {
    id: rootKipMoxCatalog

    readonly property var groups: [
        { id: "feel", title: "Feeling", icon: "󰋑" },
        { id: "expression", title: "Expression", icon: "󰞅" },
        { id: "talk", title: "Talk", icon: "󰍩" },
        { id: "move", title: "Movement", icon: "󰆾" },
        { id: "habitat", title: "Habitat", icon: "󰏘" },
        { id: "new", title: "Uncatalogued", icon: "󰘥" },
        { id: "debug", title: "Debug", icon: "󰨰" },
        { id: "hidden", title: "Hidden", icon: "󰅩" }
    ]

    readonly property var targetIcons: ({
            "fovian": "󰚩"
        })

    readonly property var actions: [
        // Feeling
        { key: "fovian.feeling", group: "feel", label: "How do you feel?", icon: "󰋑" },
        { key: "fovian.dream", group: "feel", label: "Dream something", icon: "󰒲", closes: true },

        // Expression
        { key: "fovian.sleep", group: "expression", label: "Sleep", icon: "󰒲", closes: true },
        { key: "fovian.wake", group: "expression", label: "Wake up", icon: "󰖨", closes: true },
        { key: "fovian.dance", group: "expression", label: "Dance", icon: "󰝚", closes: true },
        { key: "fovian.wave", group: "expression", label: "Wave", icon: "󰖬", closes: true },
        { key: "fovian.stretch", group: "expression", label: "Stretch", icon: "󰧑", closes: true },
        { key: "fovian.lookAtMe", group: "expression", label: "Look at me", icon: "󰈈", closes: true },
        { key: "fovian.lookAround", group: "expression", label: "Look around", icon: "󰍉", closes: true },
        { key: "fovian.rest", group: "expression", label: "Sit and rest", icon: "󰗻", closes: true },

        // Talk
        { key: "fovian.saySomething", group: "talk", label: "Say something", icon: "󰍩", choices: ["7000"], suggest: true, closes: true },
        { key: "fovian.whatsup", group: "talk", label: "What's up?", icon: "󰋗", closes: true },
        { key: "fovian.sayWordOfDay", group: "talk", label: "Word of the day", icon: "󰗊", closes: true },
        { key: "fovian.offerTip", group: "talk", label: "Offer a tip", icon: "󰌵", closes: true },
        { key: "fovian.showHablo", group: "talk", label: "Show Hablo words", icon: "󰗊", choices: ["random", "wrong", "new", "stale"], closes: true },

        // Movement
        { key: "fovian.goHome", group: "move", label: "Go home", icon: "󰋜", closes: true },
        { key: "fovian.randomBehave", group: "move", label: "Misbehave", icon: "󰑖", closes: true },
        { key: "fovian.runSequence", group: "move", label: "Run a sequence", icon: "󰐊", choices: ["going-home-to-sleep"], suggest: true, closes: true },
        { key: "fovian.screenNext", group: "move", label: "Move to the next screen", icon: "󰍹", closes: true },

        // Habitat
        { key: "fovian.skinSet", group: "habitat", label: "Wear a skin", icon: "󰏘", choices: ["assembly", "robot", "d2m2", "mor", "mok"], closes: true },
        { key: "fovian.showWindow", group: "habitat", label: "Mox's window", icon: "󰖲", closes: true },
        { key: "fovian.showDayLog", group: "habitat", label: "Today's diary", icon: "󰃭", closes: true }
    ]

    readonly property var debug: [
        "fovian.state", "fovian.sequenceState", "fovian.listSequences",
        "fovian.skinCurrent", "fovian.skinList", "fovian.universeCurrent", "fovian.universeList",
        "fovian.screenCurrent", "fovian.screenList",
        "fovian.forceLook", "fovian.forceBody", "fovian.forceVitality", "fovian.forceStatus",
        "fovian.forceGrowth", "fovian.forceUltimate", "fovian.clearTestState"
    ]

    // Raw movement and layers, timed variants of curated actions, hooks other
    // programs call, and the typo alias.
    readonly property var hidden: [
        "fovian.moveBy", "fovian.moveTo", "fovian.goTo", "fovian.goBy", "fovian.goToWith", "fovian.goByWith",
        "fovian.moveByLayer", "fovian.moveToLayer", "fovian.goToLayer", "fovian.goByLayer",
        "fovian.goToZ", "fovian.goByZ", "fovian.setZ", "fovian.z", "fovian.surfaceLayer",
        "fovian.visitBar", "fovian.fromKeeper", "fovian.saySomthing", "fovian.motion",
        "fovian.ambientBehave", "fovian.updateReaction", "fovian.clearSay", "fovian.quickEntry",
        "fovian.screenAuto", "fovian.screenSet", "fovian.universeSet", "fovian.cancelSequence",
        "fovian.showTip", "fovian.showTipKind", "fovian.showDayLogDate", "fovian.say",
        "fovian.stumble", "fovian.trip", "fovian.jump", "fovian.roll", "fovian.goHomeWith", "fovian.followCursor",
        "fovian.sleepFor", "fovian.restFor", "fovian.danceFor", "fovian.waveFor", "fovian.stretchFor",
        "fovian.lookAroundFor", "fovian.lookAtMeFor"
    ]

    readonly property var actionIndex: {
        const index = {};

        for (let rank = 0; rank < actions.length; rank++)
            index[actions[rank].key] = Object.assign({ rank: rank }, actions[rank]);
        return index;
    }

    function groupRank(id) {
        const rank = groups.findIndex(group => group.id === id);

        return rank >= 0 ? rank : groups.length;
    }

    function group(id) {
        return groups.find(candidate => candidate.id === id) || groups[groups.length - 1];
    }

    function isHidden(target, name) {
        return hidden.indexOf(target + "." + name) >= 0;
    }

    // Same shape as KipQreepCatalog.describe, plus `closes`.
    function describe(target, name) {
        const key = target + "." + name;
        const action = actionIndex[key];
        const icon = targetIcons[target] || "󰅩";

        if (action) {
            return {
                group: action.group,
                label: action.label,
                icon: action.icon || icon,
                choices: action.choices || [],
                suggest: action.suggest === true,
                toggles: null,
                closes: action.closes === true,
                rank: action.rank,
                visible: true
            };
        }

        const groupId = debug.indexOf(key) >= 0 ? "debug" : isHidden(target, name) ? "hidden" : "new";

        return {
            group: groupId,
            label: "",
            icon: icon,
            choices: [],
            suggest: false,
            toggles: null,
            closes: false,
            rank: actions.length,
            visible: groupId === "new"
        };
    }

    // `feeling` answers with Core's emotion as JSON; show it as a sentence and
    // the reasons, not as a wall of braces.
    function formatOutput(entry, text) {
        if (!entry || entry.name !== "feeling")
            return "";
        let emotion = null;
        try {
            emotion = JSON.parse(text);
        } catch (error) {
            return "";
        }
        if (!emotion || emotion.available === false || !emotion.label)
            return "Mox has not worked out how he feels yet. Ask again in a few seconds.";
        const lines = [
            "Mox feels " + emotion.label + "  ·  warmth " + Number(emotion.warmth).toFixed(2) + "  ·  energy " + Number(emotion.energy).toFixed(2),
            ""
        ];
        const reasons = emotion.reasons || [];
        for (let index = 0; index < reasons.length; index++) {
            const reason = reasons[index];
            const sign = value => (value >= 0 ? "+" : "") + Number(value).toFixed(2);
            lines.push("• " + reason.text + "  (" + sign(reason.warmth) + " / " + sign(reason.energy) + ")");
        }
        return lines.join("\n");
    }
}
