# How builds make big numbers

[Roadmap](ROADMAP.md) · [First breakthrough](STAGE_2.md) · [Story](narrative/README.md)

**Players choose how to grow. The game must be able to account for every result.** The rules below describe the intended full game. The Ranger example identifies what works today.

## What freedom means

A drop suggests a possibility. A rune changes what a skill does. A Law lets effects interact. Affixes tune the probability, timing or amount carried forward. Forging and research let players pursue a missing condition. A unique can make one connection possible while leaving the rest of the build open.

Starting class sets the introduction. Once unlocked, skills can mix wherever their results are compatible. A pure Ranger and a mixed build deserve the same victory if both deliver enough effective damage. No class check, recipe list, story reward or level automatically confers a growth tier.

## The first threshold

In the [Ranger model](../src/systems/piercing_arrow_model.gd), let *p* be the chance of a successful continuation. With Breeding Split and Pack Hunt Mark connected, a success produces two successors. The expected number per arrow is **R = 2p**. Without both connections the current model uses **R = p**.

| Continuation | R with both effects | Expected size of the next generation |
| --- | --- | --- |
| 49% | 0.98 | Shrinks |
| 50% | 1.00 | Holds steady on average |
| 51% | 1.02 | Grows while conditions last |

Even above the threshold, a single shot can end immediately. Descendants share the original expiry. Flight, turns and available targets limit how many generations actually happen. [Training presets](../content/ranger_presets.json) use 49%, 50% and **61%**. The 51% example illustrates the boundary.

In v0.5.0, [side-view combat](../src/game/side_battle.gd) rolls arrows individually through 128. [Larger groups](../src/systems/arrow_group_sampler.gd) use a bounded binomial sampler with a normal approximation for common outcomes. A group still saturates at 2⁵³ − 1. This is an interim simulation limit. The full design needs symbolic evaluation.

Iven’s workbench estimates what a change would do at full range. His field record counts the largest group that actually landed. Neither replaces the other.

## From arrows to operations

| Step | What must actually happen |
| --- | --- |
| Reproduction | A successful event creates successors that can reproduce. An Alchemist could pass potency between poison layers. A Mage could amplify a resource through a complete conversion cycle. |
| Nesting | A second skill consumes a completed result as a parameter. A third can repeat the handoff. Each transfer has a type, a deadline and a cost or retention rule. |
| Feedback | A legal return path lets a completed sequence seed a new execution. Each successful round can add a layer to a power tower. The Crown of Return supplies only the return path. |
| Higher operations | A skill can repeat an entire completed process. Increasing the number of repetitions and changing the operation itself are distinct discoveries. |
| Order feedback | A completed result determines the order of the next operation. A legal build must supply the inputs, execute the round and apply the result in battle. |

Consider a completed result of **3**. With a base of 2, using it as an exponent gives 2³ = 8. As a tower height it gives 2↑↑3 = 16. As the number of arrows between 2 and 3 it gives 2↑↑↑3 = 65,536. Changing where the result goes can matter more than raising it. Each use needs its own connection.

## What counts as real

**10¹⁰⁰** is an internal test target. **10↑↑10** is an intermediate example. The full-game benchmark is **Graham’s number, g₆₄**. Start with g₁ = 3↑↑↑↑3. Each subsequent term places as many up-arrows between two threes as the previous term’s value. Every term is finite.

- Represent enormous processes symbolically. Check small cases against direct execution, including interrupted and partial runs. Preserve the source of each input, actual losses and the time spent.
- Count only damage the build delivered. No arbitrary ceiling, tier immunity or shortcut to infinity. A forecast or a saved record earns no damage. Clear temporary chains between encounters. Keep discoveries, gear, research and records.
- Judge Spire Zero by cumulative effective damage. Any legal solution can win. There is no single-hit requirement, prescribed sequence of 64 contracts or hidden victory flag.
- Before declaring the full system complete, demonstrate obtainable clears for all three pure classes and at least three mixed builds. These examples test the system. Players remain free to find others.

## References

The [full growth specification](narrative/STORY_AND_EXPERIENCE.md#10--full-high-order-growth-specification-item-names-are-not-systems) defines the endgame. Use the [historical v1 specification](SYSTEMS_DESIGN_V1.md) for formulas and item tables only. Its ending and time estimates are superseded.

Older data cites `GAME_DESIGN_FINAL_v1.0.md`. The corresponding English sections are [Ranger 4.1](SYSTEMS_DESIGN_V1.md#41-ranger-spatial-branch-reproduction), [proxies 14](SYSTEMS_DESIGN_V1.md#14-automated-proxy-builds) and [prototype 19.1](SYSTEMS_DESIGN_V1.md#191-technical-slice).
