"""Scratch model of the gameboy run: map generation and hub economy (no combat).

A Python port of game/run/run_map.gd, character_shop.gd, character_pool.gd and the merge rule of
run_team.gd, with the numbers of content/run/run.tres (main at 5069d6d). Python's random replaces
Godot's PCG32, so single seeds differ from the game; the distributions are what matter.
Fights are not simulated: every fight is a win. That isolates the economy question.

Research for docs/research/results/19-roguelike-run-and-economy.md (2026-12-14). Not part of the game.
Usage: python3 -I 19-run-economy-model.py [all|map|today|proposals]
"""
import random
import statistics
import sys
from collections import Counter, defaultdict

# --- content/run/run.tres (verified 2026-12-14) ---------------------------------------------
BASE = dict(
    layer_min=2, layer_max=3, weight_easy=4.0, weight_hard=3.0, weight_reward=2.0,
    reward_every_layers=5, extra_link_chance=0.4, reward_item_shop_chance=0.5,
    gold_start=0, gold_easy=10, gold_hard=20, gold_boss=50, reward_gold=15,
    pool_copies=27, shop_size=5, refresh_cost=1, weight_r1=90.0, weight_r3=10.0,
    rarity_3_boost=10.0, rarity_3_boost_cap=40.0, merge_copies=3, max_rank=4,
    stat_bonus_per_rank=0.3, bench_size=10, board_size=9, starting_squad_size=3,
    hp_growth=1.035, attack_growth=1.025, hard_hp_mult=1.9, hard_attack_mult=1.5,
    interest_per=0, interest_cap=0,  # not in the game; used by proposals
    price_r1=1, price_r3=3, sell_full=True,
)
DIFFS = {"short": 12, "normal": 20, "long": 30}
# RunCharacterRow: id -> (rarity, max_hp, attack)
ROWS = {
    "archer": (1, 900, 150), "ashbrand": (1, 950, 150), "brann": (1, 1500, 120), "dax": (1, 700, 160),
    "garrow": (1, 1400, 90), "kiana": (3, 1600, 220), "liora": (1, 1050, 100), "mora": (1, 1000, 130),
    "mydei": (1, 1000, 140), "orrin": (1, 850, 100), "tamsin": (1, 800, 110), "vexa": (1, 900, 140),
    "welt": (1, 900, 150), "zephyra": (1, 620, 175),
}
STARTING_ROSTER = ["ashbrand", "liora", "tamsin", "brann"]  # content/meta/meta.tres

EASY, HARD, REWARD, BOSS = "easy", "hard", "reward", "boss"


# --- map (port of RunMap.generate) ------------------------------------------------------------
class Node:
    def __init__(self, nid, layer, kind):
        self.id, self.layer, self.kind = nid, layer, kind
        self.next = []
        self.item_shop = False


def random_kind(c, rng, fights_only):
    w = [c["weight_easy"], c["weight_hard"], 0.0 if fights_only else c["weight_reward"]]
    roll = rng.random() * sum(w)
    for k, kind in enumerate([EASY, HARD, REWARD]):
        if roll < w[k]:
            return kind
        roll -= w[k]
    return EASY


def generate_map(c, node_count, rng):
    nodes, layers = [], []
    remaining = node_count - 1
    while remaining > 0:
        size = rng.randint(c["layer_min"], c["layer_max"])
        if remaining <= c["layer_max"]:
            size = remaining
        elif remaining - size < c["layer_min"]:
            size = remaining - c["layer_min"]
        li = len(layers)
        reward_slot = rng.randint(0, size - 1) if (li + 1) % c["reward_every_layers"] == 0 else -1
        ids = []
        for i in range(size):
            kind = REWARD if i == reward_slot else random_kind(c, rng, li == 0)
            n = Node(len(nodes), li, kind)
            nodes.append(n)
            ids.append(n.id)
        layers.append(ids)
        remaining -= size
    boss = Node(len(nodes), len(layers), BOSS)
    nodes.append(boss)
    layers.append([boss.id])
    for l in range(len(layers) - 1):
        here, there = layers[l], layers[l + 1]
        for nid in here:
            nodes[nid].next.append(rng.choice(there))
        for t in there:
            if not any(t in nodes[i].next for i in here):
                singles = [i for i in here if len(nodes[i].next) < 2]
                pool = singles or here
                nodes[rng.choice(pool)].next.append(t)
        for nid in here:
            if len(nodes[nid].next) == 1 and len(there) > 1 and rng.random() < c["extra_link_chance"]:
                other = rng.choice(there)
                if other not in nodes[nid].next:
                    nodes[nid].next.append(other)
    for n in nodes:
        if n.kind == REWARD:
            n.item_shop = rng.random() < c["reward_item_shop_chance"]
    return nodes, layers


# --- economy ---------------------------------------------------------------------------------
class Hero:
    __slots__ = ("cid", "rank")

    def __init__(self, cid, rank=1):
        self.cid, self.rank = cid, rank


class Run:
    def __init__(self, c, rng, start):
        self.c, self.rng = c, rng
        self.gold = c["gold_start"]
        self.pool = {cid: c["pool_copies"] for cid in ROWS}
        self.heroes = []  # board + bench, capacity board_size + bench_size
        self.boost = 0.0
        self.offers = [None] * c["shop_size"]
        self.spent_buy = self.spent_roll = 0
        self.rolls = 0
        for cid in start:
            self.pool[cid] -= 1
            self.heroes.append(Hero(cid))
        self.refresh()

    def price(self, cid):
        return self.c["price_r1"] if ROWS[cid][0] == 1 else self.c["price_r3"]

    def weight(self, rarity):
        return self.c["weight_r3"] + self.boost if rarity == 3 else self.c["weight_r1"]

    def refresh(self):
        taken = Counter()
        for i in range(len(self.offers)):
            self.offers[i] = None
            cands = {r: [(cid, self.pool[cid] - taken[cid]) for cid in ROWS
                         if ROWS[cid][0] == r and self.pool[cid] - taken[cid] > 0] for r in (1, 3)}
            rar = [r for r in (1, 3) if cands[r] and self.weight(r) > 0]
            if not rar:
                continue
            ws = [self.weight(r) for r in rar]
            roll = self.rng.random() * sum(ws)
            chosen = rar[-1]
            for r, w in zip(rar, ws):
                if roll < w:
                    chosen = r
                    break
                roll -= w
            opts = cands[chosen]
            total = sum(n for _, n in opts)
            k = self.rng.randrange(total)
            for cid, n in opts:
                if k < n:
                    self.offers[i] = cid
                    taken[cid] += 1
                    break
                k -= n

    def capacity(self):
        return self.c["board_size"] + self.c["bench_size"]

    def bench_full(self):
        return len(self.heroes) >= self.capacity()

    def can_buy(self, slot):
        cid = self.offers[slot]
        return cid is not None and self.gold >= self.price(cid) and not self.bench_full() and self.pool[cid] > 0

    def buy(self, slot):
        cid = self.offers[slot]
        p = self.price(cid)
        self.gold -= p
        self.spent_buy += p
        self.pool[cid] -= 1
        self.offers[slot] = None
        self.heroes.append(Hero(cid))
        self.merge()
        if all(o is None for o in self.offers):
            self.refresh()

    def roll(self):
        self.gold -= self.c["refresh_cost"]
        self.spent_roll += self.c["refresh_cost"]
        self.rolls += 1
        self.refresh()

    def merge(self):
        again = True
        while again:
            again = False
            for cid in ROWS:
                for rank in range(1, self.c["max_rank"]):
                    same = [h for h in self.heroes if h.cid == cid and h.rank == rank]
                    if len(same) >= self.c["merge_copies"]:
                        keep = same[0]
                        for h in same[1:self.c["merge_copies"]]:
                            self.heroes.remove(h)
                        keep.rank += 1
                        again = True

    def sell(self, hero):
        self.gold += self.price(hero.cid) * self.c["merge_copies"] ** (hero.rank - 1)
        self.heroes.remove(hero)

    def factor(self, rank):
        return 1 + self.c["stat_bonus_per_rank"] * (rank - 1)

    def power(self, hero):
        _, hp, atk = ROWS[hero.cid]
        f = self.factor(hero.rank)
        return hp * atk * f * f

    def team_power(self, n=4):
        p = sorted((self.power(h) for h in self.heroes), reverse=True)[:n]
        return sum(p)

    def earn(self, amount):
        interest = 0
        if self.c["interest_per"]:
            interest = min(self.gold // self.c["interest_per"], self.c["interest_cap"])
        self.gold += amount + interest


# --- hub strategies --------------------------------------------------------------------------
def hub_bot(run):
    """tools/balance_sim.gd _hub: cheapest first (owned rank-1 copies win ties), at most 4 shop
    rounds, refresh only with more than refresh_cost + 2 gold and a free bench slot."""
    for _ in range(4):
        bought = True
        while bought:
            bought = False
            best, key_best = -1, 1e9
            for s, cid in enumerate(run.offers):
                if cid is None or not run.can_buy(s):
                    continue
                owned = any(h.cid == cid and h.rank == 1 for h in run.heroes)
                key = run.price(cid) + (0.0 if owned else 0.5)
                if key < key_best:
                    key_best, best = key, s
            if best >= 0:
                run.buy(best)
                bought = True
        if run.gold > run.c["refresh_cost"] + 2 and not run.bench_full():
            run.roll()
        else:
            break


def make_focused(keep_gold=0, max_rolls=999, sell_junk=False):
    """A player who builds around their squad: buys copies of heroes they own (and Kiana), refreshes
    while gold lasts (keeping keep_gold for interest), never buys other heroes."""
    def hub(run):
        targets = {h.cid for h in run.heroes} | {"kiana"}
        rolls = 0
        while True:
            for s, cid in enumerate(run.offers):
                if cid in targets and run.can_buy(s):
                    run.buy(s)
            if rolls >= max_rolls or run.gold - run.c["refresh_cost"] < keep_gold or run.bench_full():
                break
            run.roll()
            rolls += 1
    return hub


def pick_node_bot(opts):
    score = {REWARD: 4, EASY: 3, HARD: 2, BOSS: 10}  # balance_sim _smart_node with full HP (share > 0.6)
    return max(opts, key=lambda n: score[n.kind])


def pick_node_greedy(opts):
    """Takes the node that pays most gold (hard > reward > easy)."""
    score = {HARD: 3, REWARD: 2, EASY: 1, BOSS: 10}
    return max(opts, key=lambda n: score[n.kind])


def play(c, diff, seed, hub, picker=pick_node_bot, start=None):
    rng = random.Random(seed)
    nodes, layers = generate_map(c, DIFFS[diff], rng)
    erng = random.Random(seed * 7919 + 1)
    if start is None:
        start = erng.sample(STARTING_ROSTER, c["starting_squad_size"])
    run = Run(c, erng, start)
    run.max_rank_by_node = []
    path = []
    cur = None
    while True:
        opts = [nodes[i] for i in layers[0]] if cur is None else [nodes[i] for i in cur.next]
        if not opts:
            break
        hub(run)
        cur = picker(opts)
        path.append(cur.kind)
        depth = cur.layer + 1
        if cur.kind == REWARD:
            run.earn(c["reward_gold"])
            run.boost = min(run.boost + c["rarity_3_boost"], c["rarity_3_boost_cap"])
        elif cur.kind == BOSS:
            run.max_rank_by_node.append(max(h.rank for h in run.heroes))
            run.boss_power = run.team_power()
            run.gold_before_boss = run.gold
            run.boss_depth = depth
            run.earn(c["gold_boss"])
            break
        else:
            run.earn(c["gold_hard"] if cur.kind == HARD else c["gold_easy"])
        run.refresh()  # free new offers after every node
        run.max_rank_by_node.append(max(h.rank for h in run.heroes))
    run.path = path
    run.nodes_before_boss = len(path) - 1
    return run


# --- reports ---------------------------------------------------------------------------------
def map_report(c, n=4000):
    print("MAP (port of RunMap.generate, %d maps per length)" % n)
    print("length | map nodes | layers before boss = nodes a player visits | fights on bot path | rewards on bot path | reward reachable | steps with 2+ doors | steps where doors differ in kind")
    for diff, count in DIFFS.items():
        lay, fights, rewards, reach, choice, anys = [], [], [], [], [], []
        for s in range(n):
            rng = random.Random(s)
            nodes, layers = generate_map(c, count, rng)
            lay.append(len(layers) - 1)
            # walk with the bot picker
            cur, f, r, real, anyc, steps = None, 0, 0, 0, 0, 0
            while True:
                opts = [nodes[i] for i in layers[0]] if cur is None else [nodes[i] for i in cur.next]
                if not opts:
                    break
                if opts[0].kind != BOSS:
                    steps += 1
                    if len(opts) > 1:
                        anyc += 1
                    if len({o.kind for o in opts}) > 1:
                        real += 1
                cur = pick_node_bot(opts)
                if cur.kind in (EASY, HARD):
                    f += 1
                elif cur.kind == REWARD:
                    r += 1
            fights.append(f)
            rewards.append(r)
            reach.append(any(nd.kind == REWARD for nd in nodes))
            choice.append(real / steps); anys.append(anyc / steps)
        print("%-6s | %9d | %5.2f (min %d, max %d) | %4.2f | %4.2f | %3.0f%% | %3.0f%% | %3.0f%%" % (
            diff, count, statistics.mean(lay), min(lay), max(lay), statistics.mean(fights),
            statistics.mean(rewards), 100 * statistics.mean(reach), 100 * statistics.mean(anys), 100 * statistics.mean(choice)))


def econ_report(label, c, hub, picker=pick_node_bot, n=2000, diffs=("short", "normal", "long")):
    print("\n" + label)
    print("length | gold earned | spent on heroes | spent on rolls | gold left before boss | rolls | best rank at boss: 1/2/3/4 | heroes at r2+ | team power x start | first rank 3 at (share of run)")
    for diff in diffs:
        earned, buy, rollg, left, rolls, power = [], [], [], [], [], []
        rank_hist = Counter()
        r2 = []
        first3 = []
        for s in range(n):
            run = play(c, diff, s, hub, picker)
            start_power = None
            earned.append(run.gold + run.spent_buy + run.spent_roll - c["gold_start"])
            buy.append(run.spent_buy)
            rollg.append(run.spent_roll)
            left.append(run.gold_before_boss)
            rolls.append(run.rolls)
            rank_hist[run.max_rank_by_node[-1]] += 1
            r2.append(sum(1 for h in run.heroes if h.rank >= 2))
            hit = [i + 1 for i, r in enumerate(run.max_rank_by_node) if r >= 3]
            first3.append(hit[0] / (run.nodes_before_boss + 1) if hit else None)
            base = Run(c, random.Random(0), ["ashbrand", "liora", "tamsin"])
            power.append(run.boss_power / base.team_power())
        hist = "/".join("%2.0f%%" % (100 * rank_hist[k] / n) for k in (1, 2, 3, 4))
        f3 = [x for x in first3 if x is not None]
        f3s = ("%3.0f%% of runs, at %3.0f%%" % (100 * len(f3) / n, 100 * statistics.mean(f3))) if f3 else "never"
        print("%-6s | %6.1f | %6.1f | %6.1f | %6.1f | %5.1f | %s | %4.1f | %4.2f | %s" % (
            diff, statistics.mean(earned), statistics.mean(buy), statistics.mean(rollg),
            statistics.mean(left), statistics.mean(rolls), hist, statistics.mean(r2), statistics.mean(power), f3s))


def enemy_report(c):
    print("\nENEMY GROWTH (hp_growth x attack_growth by layer, the boss fights at layers+1)")
    for d in (1, 3, 5, 6, 8, 10, 12, 13):
        print("  layer %2d: hp x%.2f atk x%.2f  (hard fight hp x%.2f)" % (
            d, c["hp_growth"] ** (d - 1), c["attack_growth"] ** (d - 1), c["hp_growth"] ** (d - 1) * c["hard_hp_mult"]))


PROPOSALS = {
    "P1 lower income + interest (TFT scale)": dict(gold_start=2, gold_easy=3, gold_hard=5, reward_gold=4,
        gold_boss=10, refresh_cost=1, interest_per=5, interest_cap=2),
    "P2 keep income, raise prices": dict(price_r1=4, price_r3=10, refresh_cost=2, interest_per=10, interest_cap=3),
    "P3 flat 5 a node + interest": dict(gold_start=3, gold_easy=5, gold_hard=6, reward_gold=5, gold_boss=10,
        refresh_cost=2, interest_per=10, interest_cap=2, price_r1=1, price_r3=3),
}

if __name__ == "__main__":
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    c = dict(BASE)
    if which in ("all", "map"):
        map_report(c)
        enemy_report(c)
    if which in ("all", "today"):
        econ_report("ECONOMY today, repo bot hub (buys cheapest, max 4 refreshes per stop)", c, hub_bot, n=1000)
        econ_report("ECONOMY today, focused player (buys own heroes + Kiana, refreshes until broke)", c, make_focused(), n=1000)
    if which in ("all", "proposals"):
        for name, delta in PROPOSALS.items():
            pc = dict(BASE); pc.update(delta)
            econ_report(name + ", focused player spending all", pc, make_focused(), n=1000)
            keep = pc["interest_per"] * pc["interest_cap"] if pc["interest_per"] else 0
            if keep:
                econ_report(name + ", focused player keeping %d for interest" % keep, pc, make_focused(keep_gold=keep), n=1000)
            econ_report(name + ", repo bot", pc, hub_bot, n=1000)
