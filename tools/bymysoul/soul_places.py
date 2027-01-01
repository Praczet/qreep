"""Chooses a cell for every element of a diagram: columns are the order, rows are what keeps the
arrows straight and apart. The person's word comes last, so it wins.

place() takes what soul_reading.read() found and gives every node {"col", "row", "span"}, every
"while" arrow its {"slot"}: the column where it falls into the element that is running, and every
lane its {"row", "rows"}. How wide a column is, is for the page to say: it knows the letters.
"""

import itertools

# What a guess costs: an arrow through a box, two arrows that cross, two that share a stretch.
HIT, CROSS, SHARE = 100, 10, 4
GUESSES = 2600


def place(found):
    nodes, edges, lanes, problems = found["nodes"], found["edges"], found["lanes"], found["problems"]
    if not nodes:
        return
    used = [at for at in range(len(lanes)) if any(node["lane"] == at for node in nodes.values())]
    for at, lane in enumerate(lanes):
        if at not in used:
            problems.append(f"Lane “{lane['name']}” has nothing in it, so it is not drawn.")
    lanes[:] = [lanes[at] for at in used]
    for node in nodes.values():
        # Mentioned above the first lane: it stands in that one.
        node["lane"] = used.index(node["lane"]) if node["lane"] in used else 0 if used else -1

    if not (found["grid"] and by_hand(found)):
        columns(nodes, edges)
        rows(nodes, edges, max(1, len(lanes)))
    for move in found["moves"]:
        shift(nodes, lanes, move, problems)
    tidy(nodes, edges)
    for at, lane in enumerate(lanes):
        mine = [node["row"] for node in nodes.values() if node["lane"] == at]
        lane |= {"row": min(mine), "rows": max(mine) - min(mine) + 1}


def columns(nodes, edges):
    """After everything it waits for. Something that is added while a step runs makes that step longer."""
    after = {key: [edge for edge in edges if edge["from"] == key and not edge["while"]] for key in nodes}
    back, state = set(), {}

    for start in nodes:
        if start in state:
            continue
        state[start] = 1
        path = [(start, iter(after[start]))]
        while path:
            key, rest = path[-1]
            edge = next(rest, None)
            if edge is None:
                state[key] = 2
                path.pop()
            elif state.get(edge["to"]) == 1:
                back.add(id(edge))
            elif edge["to"] not in state:
                state[edge["to"]] = 1
                path.append((edge["to"], iter(after[edge["to"]])))

    solid = [edge for edge in edges if not edge["while"]]
    for key, node in nodes.items():
        node |= {"col": 0, "span": 1, "under": ""}
        # "Simmer longer": it comes from one question and goes straight back to it.
        out, into = [e["to"] for e in solid if e["from"] == key], [e["from"] for e in solid if e["to"] == key]
        if len(out) == 1 and out == into and len([e for e in solid if e["from"] == out[0]]) > 1 and not nodes[out[0]].get("under"):
            node["under"] = out[0]
    for _ in range(len(nodes) + 1):
        changed = False
        for key, node in nodes.items():
            if node["under"]:
                want, span = nodes[node["under"]]["col"], 1
            else:
                ends = [nodes[e["from"]]["col"] + nodes[e["from"]]["span"] for e in solid
                        if e["to"] == key and id(e) not in back and not nodes[e["from"]]["under"]]
                want = max(ends, default=0)
                last = want
                for edge in edges:
                    if edge["while"] and edge["to"] == key:
                        last = edge["slot"] = max(last + 1, nodes[edge["from"]]["col"] + 1)
                span = last - want + 1
            changed |= (want, span) != (node["col"], node["span"])
            node["col"], node["span"] = want, span
        if not changed:
            break


def cells(node):
    return range(node["col"], node["col"] + node["span"])


def rows(nodes, edges, lanes):
    """Starts with the order of the file and moves one element at a time while that helps."""
    keys = list(nodes)
    number = {key: at for at, key in enumerate(keys)}
    lane = [max(0, nodes[key]["lane"]) for key in keys]
    under = [number.get(nodes[key]["under"], -1) for key in keys]
    spans = [cells(nodes[key]) for key in keys]
    free = [at for at in range(len(keys)) if under[at] < 0]
    stacks = {}
    first = [0] * len(keys)
    for at in free:
        taken = max([stacks.get((lane[at], col), 0) for col in spans[at]])
        first[at] = taken
        for col in spans[at]:
            stacks[lane[at], col] = taken + 1
    tall = [max([top for (one, _), top in stacks.items() if one == at], default=1) for at in range(lanes)]
    room = [min(tall[at] + 1 + any(under[i] >= 0 and lane[i] == at for i in range(len(keys))), 9) for at in range(lanes)]
    base = [sum(room[:at]) for at in range(lanes)]
    lines = [(number[e["from"]], number[e["to"]], e["slot"] if e["while"] else -1) for e in edges
             if e["while"] or nodes[e["from"]]["col"] + nodes[e["from"]]["span"] <= nodes[e["to"]]["col"]]

    def globally(sub):
        return [base[lane[at]] + (sub[under[at]] + 1 if under[at] >= 0 else sub[at]) for at in range(len(keys))]

    def cost(sub, most):
        row = globally(sub)
        total = rank_cost = 0
        box = {}
        for at, span in enumerate(spans):
            for col in span:
                if (col, row[at]) in box:
                    return 10 ** 6
                box[col, row[at]] = at
        rank = {one: at for at, one in enumerate(sorted(set(row)))}
        total += 0.6 * len(rank)
        # What stands first in the file stands on top, when nothing else decides.
        total += sum(0.05 for a, b in itertools.combinations(free, 2) if lane[a] == lane[b] and spans[a][0] == spans[b][0] and row[a] > row[b])
        gaps, stretches = {}, {}
        for a, b, slot in lines:
            here, there = row[a], row[b]
            rank_cost += abs(rank[here] - rank[there])
            if slot >= 0:
                way = [(here, here)] * (slot - spans[a][-1])
                passed = [(col, here) for col in range(spans[a][-1] + 1, slot + 1)]
                down = [(slot, one) for one in range(min(here, there) + 1, max(here, there))]
                total += HIT * sum(box.get(cell, b) != b for cell in passed + down)
                total += CROSS * sum(cell in stretches for cell in down)
                best = (way, passed)
            else:
                best, least = None, None
                start, end = spans[a][-1] + 1, spans[b][0]
                for turn in range(start, end + 1):
                    passed = [(col, here) for col in range(start, turn)] + [(col, there) for col in range(turn, end)]
                    way = [(here, here)] * (turn - start) + [(here, there)] + [(there, there)] * (end - turn)
                    price = HIT * sum(cell in box for cell in passed) + 0.1 * (end - turn)
                    for step, (enter, leave) in enumerate(way):
                        for old_enter, old_leave, _, _ in gaps.get(start + step, ()):
                            price += CROSS * ((enter - old_enter) * (leave - old_leave) < 0)
                    price += SHARE * sum(any(a != x and b != y for x, y in stretches.get(cell, ())) for cell in passed)
                    if least is None or price < least:
                        best, least = (way, passed), price
                total += least
            for step, (enter, leave) in enumerate(best[0]):
                gaps.setdefault(spans[a][-1] + 1 + step, []).append((enter, leave, a, b))
            for cell in best[1]:
                stretches.setdefault(cell, []).append((a, b))
            if total >= most:
                return total
        return total + rank_cost

    def improve(sub):
        nonlocal guesses
        best = cost(sub, float("inf"))
        better = True
        while better and guesses < GUESSES:
            better = False
            for at in free:
                for to in range(room[lane[at]]):
                    if to == sub[at] or guesses >= GUESSES:
                        continue
                    new = list(sub)
                    new[at] = to
                    # Whoever stands there takes the old place.
                    for other in free:
                        if other != at and lane[other] == lane[at] and sub[other] == to and set(spans[other]) & set(spans[at]):
                            new[other] = sub[at]
                    guesses += 1
                    price = cost(new, best)
                    if price < best - 1e-9:
                        sub, best, better = new, price, True
        return best, sub

    guesses = 0
    # A second start: everything beside what leads to it. The better of the two stays.
    beside = list(first)
    for a, b, _ in sorted(lines, key=lambda line: spans[line[1]][0]):
        if under[b] < 0 and under[a] < 0 and lane[a] == lane[b]:
            want = beside[a]
            if all(other == b or lane[other] != lane[b] or beside[other] != want or not set(spans[other]) & set(spans[b]) for other in free):
                beside[b] = want
    _, sub = min((improve(start) for start in (first, beside)), key=lambda one: one[0])
    for key, row in zip(keys, globally(sub)):
        nodes[key]["row"] = row


def by_hand(found):
    """The `place` grid. False when it cannot be used, and then it says why."""
    nodes, problems = found["nodes"], found["problems"]
    names = {node["text"]: key for key, node in nodes.items()}
    spots = {}
    for row, words in enumerate(found["grid"]):
        for col, word in enumerate(words):
            if word.strip(".") == "":
                continue
            key = word if word in nodes else names.get(word)
            if key is None:
                problems.append(f"“{word}” in the place grid is not the name of an element, so that cell stays empty.")
            else:
                spots.setdefault(key, []).append((row, col))
    wrong = ""
    for key, where in spots.items():
        line, start = where[0]
        if where != [(line, start + step) for step in range(len(where))]:
            wrong = f"“{key}” stands in more than one place. Only neighbours in one row make it longer"
    lane_of = {}
    for key, where in spots.items():
        lane_of.setdefault(where[0][0], set()).add(nodes[key]["lane"])
    order = [next(iter(lane_of[row])) for row in sorted(lane_of)]
    if any(len(one) > 1 for one in lane_of.values()):
        wrong = "one row has elements of two lanes. Give each lane its own rows"
    elif len([one for one, _ in itertools.groupby(order)]) > len(set(order)):
        wrong = "the rows of a lane are not together"
    if wrong or not spots:
        problems.append(f"The place grid is not used: {wrong or 'it names no element'}.")
        return False

    lanes = [one for one, _ in itertools.groupby(order)]
    missing = [key for key in nodes if key not in spots]
    for key in missing:
        # Below the last row of its lane; the rows further down make room.
        mine = [where[0][0] for other, where in spots.items() if nodes[other]["lane"] == nodes[key]["lane"]]
        row = max(mine, default=max(where[0][0] for where in spots.values())) + 1
        if nodes[key]["lane"] not in lanes:
            lanes.append(nodes[key]["lane"])
        spots = {other: [(line + (line >= row), col) for line, col in where] for other, where in spots.items()}
        spots[key] = [(row, 0)]
    if missing:
        problems.append(f"Not in the place grid, so below it: {', '.join(missing)}.")
    found["lanes"][:] = [found["lanes"][at] for at in lanes if at >= 0]
    for key, node in nodes.items():
        node |= {"row": spots[key][0][0], "col": spots[key][0][1], "span": len(spots[key]), "under": "",
                 "lane": lanes.index(node["lane"]) if node["lane"] >= 0 else -1}
    for edge in found["edges"]:
        if edge["while"]:
            slots(nodes, found["edges"], edge["to"])
    return True


def slots(nodes, edges, key):
    """Where things fall into `key`: after the element they come from, one column each while there is room."""
    least, last = nodes[key]["col"], nodes[key]["col"] + nodes[key]["span"] - 1
    for edge in edges:
        if edge["while"] and edge["to"] == key:
            edge["slot"] = min(last, max(least, nodes[edge["from"]]["col"] + nodes[edge["from"]]["span"]))
            least = edge["slot"] + 1


def shift(nodes, lanes, move, problems):
    """`bad: above ok`. Only that one element moves; where it lands somebody makes room."""
    texts = {node["text"]: key for key, node in nodes.items()}
    who, how, whom = (one if one in nodes or one in ("above", "below", "left of", "right of") else texts.get(one, one) for one in move)
    for one in (who, whom):
        if one not in nodes:
            problems.append(f"“{one}” is not the name of an element, so “{move[0]}: {move[1]} {move[2]}” does nothing.")
            return
    node, other = nodes[who], nodes[whom]
    if who == whom:
        return
    same = node["lane"] == other["lane"]
    upward = {"above": True, "below": False}.get(how)
    if upward is not None and not same and (node["lane"] < other["lane"]) != upward:
        problems.append(f"“{move[0]}” cannot go {how} “{move[2]}”: lane “{lanes[node['lane']]['name']}” is {'below' if upward else 'above'} "
                        f"lane “{lanes[other['lane']]['name']}”. Change the order of the lanes, or the lane of the element.")
        return
    others = [one for key, one in nodes.items() if key != who]

    def taken(row, col):
        return any(one["row"] == row and set(cells(one)) & set(range(col, col + node["span"])) for one in others)

    def make_room(line, at):
        for one in others:
            one[line] += one[line] >= at

    if upward is None:
        col = other["col"] + other["span"] if how == "right of" else other["col"] - node["span"]
        row = other["row"] if same else node["row"]
        if col < 0 or taken(row, col):
            at = other["col"] + (other["span"] if how == "right of" else 0)
            for _ in range(node["span"]):
                make_room("col", at)
            col = at
    else:
        col = other["col"]
        if same:
            row = other["row"] + (-1 if upward else 1)
            mine = [one["row"] for one in others if one["lane"] == node["lane"]] + [node["row"]]
            if taken(row, col) or not min(mine) <= row <= max(mine):
                row = other["row"] + (0 if upward else 1)
                make_room("row", row)
        else:
            row = node["row"]
            if taken(row, col):
                make_room("row", row + 1)
                row += 1
    node |= {"row": row, "col": col}


def tidy(nodes, edges):
    """Without the rows and columns nobody stands in, and never below zero."""
    lines = sorted({node["row"] for node in nodes.values()})
    used = sorted({col for node in nodes.values() for col in cells(node)})
    for node in nodes.values():
        node["row"] = lines.index(node["row"])
        node["col"] = used.index(node["col"])
    for key in {edge["to"] for edge in edges if edge["while"]}:
        slots(nodes, edges, key)
