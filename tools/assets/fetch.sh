#!/usr/bin/env bash
# Downloads the CC0 packs (art, sound, music; all on OpenGameArt) and copies the files the game
# uses into godot/assets/. The copies are committed; rerun only to add or refresh files.
# Licences and URLs: CREDITS.md. Manifest: tools/assets/manifest.tsv.
set -euo pipefail

for tool in curl python3 sha256sum ffmpeg; do
  command -v "$tool" >/dev/null || { echo "fetch: '$tool' is required but not installed" >&2; exit 1; }
done

root="$(cd "$(dirname "$0")/../.." && pwd)"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/umbral-hollow/assets"
mkdir -p "$cache"

# archive name, sha256, url
archives=(
  "town.zip 11c32d7416814e1832c502e76426623065792c3d95a8514be42e59fe6b0b0651 https://opengameart.org/sites/default/files/gothicvania-town-files.zip"
  "patreon.zip 081a88f814d1c38b57a97af3659723bb15ed655e00847fcba0d8c08f4b98757f https://opengameart.org/sites/default/files/%20gothicvania%20patreon%20collection.zip"
  "church.zip c4c78b80905022d3325212b58271044bdd4b92d1f7724fe94aee0107ba3c8169 https://opengameart.org/sites/default/files/gothicvania%20church%20files.zip"
  "cemetery.zip 992f3792b49391da4d97c29da47c8f3d2f438ca10d7db03f9a3166d655600871 https://opengameart.org/sites/default/files/gothicvania-cemetery-files_1.zip"
  "swamp.zip a400c0a7393ca8ae73142adef9dd970d7cd561bb54852d18678843c3b2eef6a3 https://opengameart.org/sites/default/files/gothicvania_swamp_files.zip"
  "heavyboss2.ogg 7c13288e62674ba3023079c3e6fe48be304a5a0371c6fa6f0b3b62e4f703b75c https://opengameart.org/sites/default/files/heavy_boss_battle_2_bpm110_0.ogg"
  "hardboss1.ogg f245060a9bd0ddf0c1ec2b60af47d914d94e2fe53d6f1bbd442163f46c04a30b https://opengameart.org/sites/default/files/hard_boss_battle_1_bpm200_0.ogg"
  "battletheme.ogg 9a63f74305f5cbce8374a72a027a645c07c97663255aba0b817bc1f70c432ed5 https://opengameart.org/sites/default/files/CleytonRX%20-%20Battle%20RPG%20Theme%20Var_0.ogg"
  "heavyboss1.ogg 4db07e3d7c7ed1bc662cea9481b87d53ad29c105dd921d1006373242bf459b8d https://opengameart.org/sites/default/files/heavy_boss_battle_1_bpm200_0.ogg"
  "magic9.zip a69e64a0345832a6a68da88fbb34bbb0ba784c1173f8a88205041eb7721be18d https://opengameart.org/sites/default/files/magic_pack_9_files.zip"
  "rpgsfx.zip 1c2f06ff4e8563b5b8b745b23cf213c1474142a69bb82bd8f5e10d9b3f7a7bbd https://opengameart.org/sites/default/files/80-CC0-RPG-SFX_0.zip"
  "sfx100.zip a5c135878c132f1c59cca54e60061c296cd0ac27ad031ca2c41b8cd5cab3c706 https://opengameart.org/sites/default/files/100-CC0-SFX_0.zip"
  "swishes.zip 7980215241b739a787dcf26f660ce510bb237900968789395a86911619795693 https://opengameart.org/sites/default/files/swishes.zip"
  "shrine.ogg 9580618dc851f70c3a11b5ff87672867de44cd38b35dabf926d6befde20e78d0 https://opengameart.org/sites/default/files/qubodup-yd-DarkShrineLoop-OpenGameArt.ogg"
  "dungeon.ogg 18da6d6c4492d744f5ebde5bb128a636770df4197d2d4a0b5e8d65df6e27f57b https://opengameart.org/sites/default/files/dungeon002.ogg"
  "town_waltz.ogg 4a1fe1256237bc300dc57cb0d80315cd26316a7e5c0a232cd60991931fec5965 https://opengameart.org/sites/default/files/apparitions_ball.ogg"
  "veranda.ogg 877e1f7eb5eb5507039ad6a64b2e3f58d167e273afba52a25d7a8c19c9ec85f2 https://opengameart.org/sites/default/files/cursed_tower_veranda_loop.ogg"
  "cavern.ogg 3e364b94dc1fceff13d8d067af9f034f297cfa5d15ff9cecfbe02fd857801dce https://opengameart.org/sites/default/files/dark_cavern_ambient_001.ogg"
  "metal9.wav 1d82943900929e5714426e50a7456e8414353c3b61a4c7fb7fc8d4ebb2195570 https://opengameart.org/sites/default/files/boss_battle_9_metal_loop.wav"
  "epicboss.wav 35f75b4381dfbb053992876f7dfc567d9fd959d61b73954d5b1cd519753e7df1 https://opengameart.org/sites/default/files/Juhani%20Junkala%20-%20Epic%20Boss%20Battle%20%5BSeamlessly%20Looping%5D.wav"
  "metal2.zip 27845e601593ec3348488b0479111cda656a97127ef69a066256f7c967e125ab https://opengameart.org/sites/default/files/boss_battle_%232_metal_pack.zip"
  "pursuit.wav e4f3be098b50213b56a60aefe60fffae79cd9f7c9008088f93c187ef1bbc856b https://opengameart.org/sites/default/files/determined_pursuit_loop.wav"
  "notanoption.ogg 9730739f83f47247eb55d8acd7bac8e77725662c58adeb2d2cee3b48932d4b9f https://opengameart.org/sites/default/files/Fighting%20is%20not%20an%20option.ogg"
  "fight.wav 4e9614d4bc07e91e4d279199fbef4ab1b02ec190e4c47f5d1741e44b25e87ba9 https://opengameart.org/sites/default/files/fight_looped.wav"
  "darkmemories.ogg 514c8f2ae4b2ff057cc46fd13106128c21125a3398aba5998f07062543ac075d https://opengameart.org/sites/default/files/Dark%20Memories.ogg"
  "midnightcem.ogg 955167981b38a9dd8e435bbd06b462182c76806824ccd3b851f7702c0e42b55b https://opengameart.org/sites/default/files/Midnightcem_0.ogg"
  "swamp_loop.ogg 972a1b92ff6d9e026bb2b8ee8b665bcbbc3f29e744ed452875013804dd669681 https://opengameart.org/sites/default/files/swamp_in_game.ogg"
  "church_loop.ogg c08353261a113b86267827ad6f5912838c877dbd7a34b944ba33b1731561b535 https://opengameart.org/sites/default/files/church_in_game.ogg"
  "lullaby.flac 808a1a2e0eef7e611b3ce6c99577525502b01f898685dce70ac9b15485b3e9fb https://opengameart.org/sites/default/files/moonlit_lullaby_for_the_lost_loop.flac"
  "clocktower.mp3 2a1e2006ccdc151aa237c67131d0ccacbde40303616c15a2330e3234ab925316 https://opengameart.org/sites/default/files/cubed%20-%20clocktower.mp3"
  "bellgrave.ogg 39401d3412c8f93ec6ea4e4611c5684d58190d40ab025560925ca1f22838501a https://opengameart.org/sites/default/files/bellgrave_0.ogg"
  "battle_a.mp3 6042399782e581d753d616bc703e66483d5eccb5fb687a20c9a552d68c49e620 https://opengameart.org/sites/default/files/battleThemeA.mp3"
  "the_rush.mp3 25f3056aa69985f878fd70526b4661d3f0492f1c4adb1174dadea837ac265f5d https://opengameart.org/sites/default/files/The%20Rush.mp3"
  "sinister.wav 32449627faddd1458b00b12513c991457a84b0036e6a40cfa250f9f057b30e27 https://opengameart.org/sites/default/files/Sinister%20Boss%20Appears.wav"
  "fallnightmares.wav 08495161ba55bb5ae0bed21ee5205b671373d09ffce3bc19417b8c023856f962 https://opengameart.org/sites/default/files/Fall%20of%20Nightmares%20%5Borchestral%5D_mastered.wav"
  "endgame.wav 3cf6f2cb4eb4c22d86da2a5fc6dbada9d9484f57f42e017f5c9b7e6096796bd6 https://opengameart.org/sites/default/files/ChoirChordsBassMaster.wav"
  "dramatic.wav f0cbc3f72525df74f1de3be122e13e8c4116f109a3344df0d94aa9579b96a715 https://opengameart.org/sites/default/files/Heavy%20Concept%20A%20Bass%20Master.wav"
  "wolfbattle.mp3 dde7bd4f10bde031800ba8e22151fad591b7c13e1c9ae51920341b4e4ae37be5 https://opengameart.org/sites/default/files/Battle.mp3"
  "evilapproach.wav 83d7026741ec6a34922acc39d1b1562caff2387bcea5f50cea676c96856ca5b3 https://opengameart.org/sites/default/files/Evil%20Approach.wav"
  "towerinn.wav e18b497fb0edde74a745c4b5a0b90b3fc346c44555f33e3a1485411bbcc171bc https://opengameart.org/sites/default/files/Loop_The_Old_Tower_Inn.wav"
  "laments.flac 13b3be2fcb2a338962090d617d0c3940f58a03d82a3f9dcac779d2014e463a2f https://opengameart.org/sites/default/files/Lament%20of%20the%20War%20-%20Lossless%20FLAC.flac"
  "battle_b.mp3 8476ce29692d8d317a7d79628af967448ec09d9f66efe692a597336c5cea2629 https://opengameart.org/sites/default/files/battleThemeB.mp3"
)

for entry in "${archives[@]}"; do
  read -r name sum url <<<"$entry"
  file="$cache/$name"
  if [[ ! -f "$file" ]] || ! echo "$sum  $file" | sha256sum -c --quiet - 2>/dev/null; then
    curl -fL --retry 3 "$url" -o "$file"
    echo "$sum  $file" | sha256sum -c --quiet - \
      || { echo "fetch: $name does not match its pinned sha256; the upstream file changed, check it then update the hash" >&2; exit 1; }
  fi
done

python3 -I - "$cache" "$root/tools/assets/manifest.tsv" "$root/godot/assets" <<'EOF'
import fnmatch, io, re, subprocess, sys, zipfile
from pathlib import Path
from PIL import Image

## Masters mixed softer than the rest of the soundtrack, normalised to its loudness.
QUIET_MASTERS = {"audio/music/bailli.ogg", "audio/music/bailli_2.ogg", "audio/music/bailli_3.ogg", "audio/music/prieur.ogg", "audio/music/prieur_2.ogg", "audio/music/prieur_3.ogg", "audio/music/champion.ogg", "audio/music/house.ogg", "audio/music/rive.ogg"}


def strip(z, pattern):
    """Numbered frames matching `pattern`, side by side in frame order, as PNG bytes."""
    names = sorted(fnmatch.filter(z.namelist(), pattern), key=lambda n: int(re.findall(r"\d+", n.rsplit("/", 1)[-1])[-1]))
    if not names:
        sys.exit(f"fetch: no frames match {pattern}")
    frames = [Image.open(io.BytesIO(z.read(n))).convert("RGBA") for n in names]
    sheet = Image.new("RGBA", (frames[0].width * len(frames), frames[0].height))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i * frames[0].width, 0))
    out = io.BytesIO()
    sheet.save(out, "PNG")
    return out.getvalue()


cache, manifest, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
for line in manifest.read_text().splitlines():
    if not line.strip() or line.startswith("#"):
        continue
    archive, member, dest = line.split("\t")
    target = out / dest
    target.parent.mkdir(parents=True, exist_ok=True)
    if member == "-":  # a single downloaded file, not an archive
        data = (cache / archive).read_bytes()
    else:
        with zipfile.ZipFile(cache / archive) as z:
            data = strip(z, member) if "*" in member else z.read(member)  # frames joined into a strip
    source = archive if member == "-" else member
    if dest.endswith(".ogg") and not source.endswith(".ogg"):  # WAV, MP3 or FLAC: Ogg Vorbis, kept small
        louder = ["-af", "loudnorm=I=-10:TP=-1.5:LRA=11"] if dest in QUIET_MASTERS else []
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "pipe:", "-vn", *louder, "-c:a", "libvorbis", "-q:a", "5", str(target)], input=data, check=True)
    else:
        target.write_bytes(data)
    print(dest)
EOF
python3 -I "$root/tools/assets/bare_hero.py" "$root/godot/assets/gothicvania/hero"
python3 -I "$root/tools/assets/town_tiles.py" "$root/godot/assets/gothicvania/town"
python3 -I "$root/tools/assets/church_tiles.py" "$root/godot/assets/gothicvania/church"
python3 -I "$root/tools/assets/swamp_tiles.py" "$root/godot/assets/gothicvania/swamp"
