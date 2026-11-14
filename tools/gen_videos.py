"""tools/exercise_videos.json -> HomeSports/Core/Data/ExerciseVideos.swift

Her hareket için seçili YouTube videosu JSON'daki "pick" alanındadır ({id, title, channel, length}).
Bir videoyu değiştirmek için "pick"i düzenle ve bu betiği proje kökünden çalıştır.
"""
import json

SRC = "tools/exercise_videos.json"
OUT = "HomeSports/Core/Data/ExerciseVideos.swift"


def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


data = json.load(open(SRC, encoding="utf-8"))
lines = ["// ÜRETİLMİŞ DOSYA — elle düzenleme. Kaynak: tools/exercise_videos.json",
         "// Bir videoyu değiştirmek için JSON'daki \"pick\" alanını güncelle ve `python3 tools/gen_videos.py` çalıştır.",
         "", "enum ExerciseVideos {", "    static let byExerciseID: [String: YouTubeVideo] = ["]
for ex_id in sorted(data):
    p = data[ex_id]["pick"]
    lines.append(f'        "{ex_id}": YouTubeVideo(id: "{p["id"]}", title: "{esc(p["title"])}", '
                 f'channel: "{esc(p["channel"])}", seconds: {p["length"]}),')
lines[-1] = lines[-1].rstrip(",")
lines += ["    ]", "}", ""]
open(OUT, "w", encoding="utf-8").write("\n".join(lines))
print(f"{len(data)} video yazıldı -> {OUT}")
