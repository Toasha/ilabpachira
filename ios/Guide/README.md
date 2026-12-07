# ウィジェットの置き方の動画

アプリの右上の「i」から開く動画の元。Remotion で描いている(Hamon の Design/Promo と同じ作り)。
720×1280、30fps、5場面で15秒。くり返し流す。明るい版と暗い版がある。

## 書き出し

```bash
npm install
./node_modules/.bin/remotion render src/index.ts WidgetGuide out/widget-guide.mp4 --codec=h264 --crf=26 --enforce-audio-track
./node_modules/.bin/remotion render src/index.ts WidgetGuideDark out/widget-guide-dark.mp4 --codec=h264 --crf=26 --enforce-audio-track
cp out/widget-guide.mp4 out/widget-guide-dark.mp4 ../Pachira/Resources/
```

- `--enforce-audio-track` は外さない。無音の音声が入っている間だけ、ホーム画面に移っても小窓(ピクチャインピクチャ)が残る。
- 置き場の道のりに日本語があると、書き出しが「Target closed」で落ちる。その時は `node_modules` を英字だけの場所に置き、ここからはリンクにする(写した先のフォルダ名も `node_modules` にする)。
- 1コマだけ見る: `./node_modules/.bin/remotion still src/index.ts WidgetGuide out/f.png --frame=440`
