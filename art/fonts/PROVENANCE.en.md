# Font Provenance and Licenses

This English companion explains the original [provenance record](PROVENANCE.md).
That dated source record is preserved verbatim, as are all upstream license files.
Neither the fonts nor their import settings change as part of the English-source
migration or the Simplified Chinese localization. The original record's Chinese
coverage checks remain relevant: the interface is now offered in English and
Simplified Chinese (see [LANGUAGE_POLICY.md](../../docs/LANGUAGE_POLICY.md)), and
these complete SC fonts render the Chinese catalog without system fallback.

## Side-view typography

The 2026-12-15 update uses Cinzel at weight 700 for Latin display text and Barlow Semi Condensed Medium for reading. Barlow Semi Condensed SemiBold carries controls, values and combat damage. Noto Serif CJK SC Medium and Noto Sans CJK SC Medium supply the matching Chinese glyphs. The runtime selects the Cinzel weight using the original variable font.

These files are the unmodified Google Fonts originals used for the approved previews. The links point to upstream paths. The hashes identify the exact local copies. All three desktop export presets include the upstream licenses using `art/fonts/LICENSE-*.txt`.

| Source and local filename | SHA-256 |
| --- | --- |
| [Cinzel-Variable.ttf](https://raw.githubusercontent.com/google/fonts/main/ofl/cinzel/Cinzel%5Bwght%5D.ttf) | `f4d83d34d1f6c741193e4acf4b3dff9531e5a67b6aa65228d00a7db72a4e0f34` |
| [BarlowSemiCondensed-Medium.ttf](https://raw.githubusercontent.com/google/fonts/main/ofl/barlowsemicondensed/BarlowSemiCondensed-Medium.ttf) | `4998b693a190b76f2b11315844345a8546c1e2e6a320905507a9eed04edf8b48` |
| [BarlowSemiCondensed-SemiBold.ttf](https://raw.githubusercontent.com/google/fonts/main/ofl/barlowsemicondensed/BarlowSemiCondensed-SemiBold.ttf) | `bd299f4bc5b44d30be8d42e9bad3a5df7d66af1cd55d0ed72a8b8916360a1424` |
| [LICENSE-cinzel.txt](https://raw.githubusercontent.com/google/fonts/main/ofl/cinzel/OFL.txt) | `f2b3029aba64c378bf0963b62945eee15e564fe4330b934c8f2eb058282b5e83` |
| [LICENSE-barlow.txt](https://raw.githubusercontent.com/google/fonts/main/ofl/barlowsemicondensed/OFL.txt) | `186d750eb496a4c17a76385f82be6aea2ac1cf2de074a811d63786cf374ea73f` |

## Original Chinese typefaces

The 2026-10-08 record assigns **Noto Serif CJK SC Medium** to titles, narrative,
and body text, and **Noto Sans CJK SC Medium** to buttons, options, inputs, and
numeric cards. Body text is 22 px, supporting text is at least 18 px, with shared
line spacing and a one-pixel shadow. Both are complete official SC OTF files:
no subsetting, outline modification, or synthetic bold.

Upstream: [Noto CJK](https://github.com/notofonts/noto-cjk), pinned commit
`f8d157532fbfaeda587e826d4cd5b21a49186f7c`.

- Serif source: `Serif/OTF/SimplifiedChinese/NotoSerifCJKsc-Medium.otf`
- Sans source: `Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Medium.otf`
- Upstream `Serif/LICENSE` and `Sans/LICENSE` are retained unchanged as
  `LICENSE-noto-serif.txt` and `LICENSE-noto-sans.txt`.

| File | Size | SHA-256 |
| --- | --- | --- |
| `NotoSerifCJKsc-Medium.otf` | 24,805,308 B | `19322be2ecf5dd2abd546db7a86cc83c286026cbd28593583bfcfd721e48c9fe` |
| `NotoSansCJKsc-Medium.otf` | 16,523,632 B | `ca094f6b0001fb048ca39ddd797a0cdb0179e1e55c6561e111c49c3e6a61d7b7` |

Embedded copyrights identify Adobe, 2017-2024 for Serif and 2014-2021 for Sans.
Both use SIL OFL 1.1, permitting redistribution with the game. Full licenses and
embedded copyright metadata are retained. The export include filter covers all Noto licenses.

`ShellTheme.create()` loads its fonts from this directory, not from developer
machine fonts or `SystemFont`. System fallback is disabled in import settings
(`allow_system_fallback=false`) so missing glyphs cannot be concealed by the
development environment.

## Historical Regular-Font Pipeline

The 2026-09-14 record describes a former local source:

- `/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc`
- Size: 19,484,784 B
- SHA-256: `b76b0433203017ca80401b2ee0dd69350349871c4b19d504c34dbdd80541690a`
- Debian package: `fonts-noto-cjk 1:20240730+repack1-1build1`

The collection contained 10 faces, verified with `fc-scan`: indices 0-4 were
Noto Sans CJK JP, KR, SC, TC, and HK; indices 5-9 were their Mono counterparts.
The old pipeline extracted index 2 (SC) into a standalone OTF to avoid selecting
the collection's default JP face. Historical derivatives were identified as
`mib-repack` rather than passed off as upstream releases.

The 2026-10-09 record states that the Regular repackaged font, import settings,
and dedicated repackaging tools were removed. Their bytes and source history
remain traceable in Git. They are not in the current package, and this directory
does not provide the old write-capable font production entry point.

## Original License Evidence

`LICENSE-noto-cjk.txt` is recorded as a byte-for-byte copy of
`/usr/share/doc/fonts-noto-cjk/copyright`, verified by `cmp` and matching SHA-256.
The original record cites:

```text
Line 213  Files: *
Line 214  Copyright: 2010-2012, Google Corporation
Line 215  License: SIL-1.1
```

The full SIL Open Font License 1.1 appears at lines 223-313 of that file.
Redistribution and modification, including subsetting, require retaining the
copyright and license. Both are included here. The Debian copyright file did
not declare a Reserved Font Name. This companion is explanatory, not a
replacement for the original legal text.

## Recorded Limits

- The complete upstream SC faces retain 44,810 code points, not every Unicode
  CJK character. New characters outside that cmap require a compliant fallback
  font or replacement symbol and renewed glyph validation.
- Only Serif/Sans Medium are bundled; the theme declares no separate Bold face.
- Uncompressed sources are approximately 24.8 MB for Serif and 16.5 MB for Sans.
  Any future subsetting requires a fresh missing-glyph review.
