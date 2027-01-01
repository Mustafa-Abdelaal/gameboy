# Third-party assets (index)

Every third-party file in the repo (models, textures, sounds, fonts, add-ons) gets a row in one of the files in `docs/assets/`.

- A new hero's rows go in `docs/assets/<hero id>.md`. The hero id is the folder name used in `pipeline/` and `assets/characters/`.
- Anything not tied to exactly one hero goes in the matching `docs/assets/shared-*.md` file.
- Never add rows to this index.

If a hero has no file yet, create it with one line saying what it is, an empty line, then these two lines, then your rows:

```
| File or folder | What it is | Source URL | Author | License | Added |
|---|---|---|---|---|---|
```

## Heroes

- [Acheron](assets/acheron.md)
- [Alice](assets/alice.md)
- [Archer](assets/archer.md)
- [Gilgamesh](assets/gilgamesh.md)
- [Gintoki](assets/gintoki.md)
- [Hashirama](assets/hashirama.md)
- [Himeko](assets/himeko.md)
- [Iruka](assets/iruka.md)
- [Josuke (and his stand, Crazy Diamond)](assets/josuke.md)
- [DIO (and his stand, The World)](assets/dio.md)
- [Jolyne (and her stand, Stone Free)](assets/jolyne.md)
- [Joseph Joestar](assets/joseph.md)
- [Giorno (and his stand, Gold Experience)](assets/giorno.md)
- [Jotaro (and his stand, Star Platinum)](assets/jotaro.md)
- [Kafka](assets/kafka.md)
- [Jingliu](assets/jingliu.md)
- [Kenshiro](assets/kenshiro.md)
- [Kiana](assets/kiana.md)
- [Kurama](assets/kurama.md)
- [La Signora](assets/lasignora.md)
- [Madara](assets/madara.md)
- [Mash](assets/mash.md)
- [Minato](assets/minato_edo.md)
- [Mydei](assets/mydei.md)
- [Naruto (The Last)](assets/naruto_last.md)
- [Jiraiya (Sage Mode)](assets/jiraiya_sage.md)
- [Mecha-Naruto](assets/mecha_naruto.md)
- [Phainon](assets/phainon.md)
- [Raiden Mei](assets/raiden_mei.md)
- [Raiden Shogun](assets/raiden_shogun.md)
- [Saber](assets/saber.md)
- [Shirou](assets/shirou.md)
- [Shisui](assets/shisui.md)
- [Silver Wolf](assets/silwolf.md)
- [Lancer](assets/lancer.md)
- [Sonic (and Shadow, his skin)](assets/sonic.md)
- [Welt](assets/welt.md)

## Shared

- [shared-animations](assets/shared-animations.md): animation clips and test bodies used by more than one hero
- [shared-arenas](assets/shared-arenas.md): arenas and ultimate sets used by more than one hero, or by the battle stage
- [shared-effects](assets/shared-effects.md): effect pictures used by more than one hero
- [shared-enemies](assets/shared-enemies.md): enemies and bosses (models, effects, sounds, icons)
- [shared-models](assets/shared-models.md): weapons, face pictures, placeholders and model pieces used by more than one hero
- [shared-sounds](assets/shared-sounds.md): music, sound effects and voices that cover several heroes
- [shared-tools](assets/shared-tools.md): add-ons and tools
- [shared-ui](assets/shared-ui.md): fonts, icons, menu pictures and menu references
