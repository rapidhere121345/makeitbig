# How builds make big numbers

[Roadmap](ROADMAP.md) · [First breakthrough](STAGE_2.md) · [Story](narrative/README.md)

**Players choose how to grow. The game must be able to account for every result.** The Ranger campaign implements a finite set of operations. The longer manuscript also explores other classes.

## What freedom means

A drop suggests a possibility. A rune changes what a skill does. A Law lets effects interact. Affixes tune the probability, timing or amount carried forward. Forging and research let players pursue a missing condition. A unique can make one connection possible while leaving the rest of the build open.

v1.0.0 follows one Ranger. In the Spire, any build that delivers enough damage wins. Part ownership, level and saved records grant no damage.

## The first threshold

In the [Ranger model](../src/systems/piercing_arrow_model.gd), let *p* be the chance of a successful continuation. With Breeding Split and Pack Hunt Mark connected, a success produces two successors. The expected number per arrow is **R = 2p**. Without both connections the current model uses **R = p**.

| Continuation | R with both effects | Expected size of the next generation |
| --- | --- | --- |
| 49% | 0.98 | Shrinks |
| 50% | 1.00 | Holds steady on average |
| 51% | 1.02 | Grows while conditions last |

Even above the threshold, a single shot can end immediately. Descendants share the original expiry. Flight, turns and available targets limit how many generations actually happen. [Training presets](../content/ranger_presets.json) use 49%, 50% and **61%**. The 51% example illustrates the boundary.

In v1.0.0, [side-view combat](../src/game/side_battle.gd) rolls arrows individually through 128. [Larger groups](../src/systems/arrow_group_sampler.gd) use a bounded binomial sampler with a normal approximation for common outcomes. A group still saturates at 2⁵³ − 1. That limit applies to physical groups. Spire operations use a separate symbolic representation.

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

## What the Spire computes

The [sequence](../src/systems/spire_sequence.gd) reads actual impacts, including their power, group size, generation and critical status. An arrow nock changes how those hits earn charge. Mark and Dash each need a target. An interruption can erase a pending half hit or the retained result. The Crown only returns a completed Dash. The next round still costs fresh hits.

| Connection | Result |
| --- | --- |
| Ember seal | Spend charge c for 10^c. The first Mark needs at least 100. |
| Echo step with Ember | Raise ten to the sealed result. With a return, Mark uses the last result as its next exponent and costs at least ten new charge. |
| Pattern or Prism seal | Three beats give 3^3. Each requires 30 or 42 charge per seal respectively. A critical hit counts twice with Prism. |
| Fold step | Repeat the previous operation at the next order. Starting from 3^3, the first three folds give 3↑↑3, 3↑↑↑3 and g₁. |
| Turning or Long path | After three or four folds, put the returned result in the order position. Echo with a pattern and Turning can put 27 directly in that position. |

In [SpireNumber](../src/systems/spire_number.gd), exp10^h(c) applies the operation x ↦ 10^x to c exactly h times. F(k) puts k arrows between two threes. F^d(k) applies F exactly d times. The game displays F^d(4) as g followed by d. Reusing a returned expression as the order applies F once more.

The [damage ledger](../src/systems/spire_damage.gd) retains coefficients in half units. At the Archive, decimal carries let ten 10^99 hits reach 10^100. At the larger targets, the next smaller reachable expression is too small for even a whole fight of those terms to supply a missing half. This comparison relies on the authored targets, finite time limits and reachable expressions. New operations need new comparison tests.

## What counts as real

**10¹⁰⁰** is the Archive target. The Kiln asks for **10↑↑10**. The full-game benchmark is **Graham’s number, g₆₄**. Start with g₁ = 3↑↑↑↑3. Each subsequent term places as many up-arrows between two threes as the previous term’s value. Every term is finite.

- Represent enormous processes symbolically. Check small cases against direct execution, including interrupted and partial runs. Preserve the source of each input, actual losses and the time spent.
- Count only damage the build delivered. No arbitrary ceiling, tier immunity or shortcut to infinity. A forecast or a saved record earns no damage. Clear temporary chains between encounters. Keep discoveries, gear, research and records.
- Judge Spire Zero by cumulative effective damage. Any legal solution can win. There is no single-hit requirement, prescribed sequence of 64 contracts or hidden victory flag.
- Test the Ranger with self-found gear, a second solution and a failed retry. Other classes and mixed builds remain future work.

## References

The [full growth specification](narrative/STORY_AND_EXPERIENCE.md#10--full-high-order-growth-specification-item-names-are-not-systems) defines the endgame. Use the [historical v1 specification](SYSTEMS_DESIGN_V1.md) for formulas and item tables only. Its ending and time estimates are superseded.

Older data cites `GAME_DESIGN_FINAL_v1.0.md`. The corresponding English sections are [Ranger 4.1](SYSTEMS_DESIGN_V1.md#41-ranger-spatial-branch-reproduction), [proxies 14](SYSTEMS_DESIGN_V1.md#14-automated-proxy-builds) and [prototype 19.1](SYSTEMS_DESIGN_V1.md#191-technical-slice).
