# 小小夢魔：水溶液秘境

給翰林版國小五年級上學期自然第三單元「神奇的水溶液」使用的 3D 探究遊戲。作品採用原創的昏暗童話夢境、暖色星燈與友善精靈角色，讓學生在安全的虛擬實驗室解題。

## 關卡

1. **月影結晶室**：選擇合適的方法，分離溶解於水中的鹽。通關後會說明水分蒸發、鹽晶留下，以及溶解不等於消失。
2. **石蕊星塔**：逐瓶選用紅、藍色石蕊試紙，觀察顏色變化，再把 A、B、C 瓶分類為酸性、鹼性或中性。

答錯時會顯示提示，學生可以重新作答。每關各得 0–100 分，畫面會持續顯示本關與總分；最後會呈現兩關分數、收集到的 KEY 與學習成果。遊戲提醒學生不可品嚐不明水溶液。

## 開啟遊戲

使用 Godot 4.7 或更新版本開啟 `project.godot`，執行主場景。所有關卡互動皆可用滑鼠操作。

## 瀏覽器遊玩

推送至 `main` 後，GitHub Actions 會匯出 Web 版本並部署到 GitHub Pages。部署完成後可直接在瀏覽器遊玩：

https://joker-master03.github.io/Game2-4/

## Blender 角色模型

- `BlenderSource/little_dreamer.blend`：可在 Blender 5.3 開啟的原創精靈模型與攝影棚場景。
- `little_dreamer.glb`：遊戲中使用的 3D 角色。
- `BlenderSource/CreateDreamer.py`：重新製作角色模型與 GLB 的 Blender Python 腳本。
- `BlenderSource/little_dreamer_preview.png`：角色模型預覽圖。

## 字型

瀏覽器版內含 Noto Sans TC 字型，確保繁體中文不依賴玩家電腦已安裝的字型；字型依 SIL Open Font License 1.1 授權，詳見 `Fonts/OFL.txt`。

課程對照依據：翰林五上第三單元的水溶液分離與酸鹼性學習目標。關卡內容為原創改編，並非課本頁面重製。
