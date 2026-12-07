// ウィジェットの置き方の動画で使う部品(Hamon の置き方の動画と同じ作り)。
// 画面は本物を撮らず、アイコンや一覧を単純な形に置きかえて描く(デフォルメ)
import { loadFont } from "@remotion/google-fonts/ZenMaruGothic";
import React from "react";
import { AbsoluteFill, Easing, Img, interpolate, staticFile, useCurrentFrame } from "remotion";

const { fontFamily } = loadFont("normal", { weights: ["400", "700"] });

export const FONT = fontFamily;
export const W = 720;
export const H = 1280;
export const BEAT = 90; // 1場面3秒(30fps)
export const ease = Easing.bezier(0.16, 1, 0.3, 1);

// 明るい版と暗い版を書き出し、アプリは端末の表示モードに合わせて選ぶ(色はアプリの Theme と同じ)
const LIGHT = {
  bg: "#E9F2E6",
  text: "#2C3E29",
  wave: "#628E4B", // 押した時の輪と、選んだ所の印
  button: "#7FAE64", // 済みの札と同じ緑
  screen: "#DCE8D7",
  frame: "#ffffff",
  sheet: "#F6FAF4",
  ph: "rgba(44, 62, 41, 0.13)", // アイコンや文字の代わりの形
  phDark: "rgba(255, 255, 255, 0.22)",
  field: "rgba(44, 62, 41, 0.06)",
  dock: "rgba(255, 255, 255, 0.45)",
  chip: "rgba(255, 255, 255, 0.7)",
  card: "linear-gradient(160deg, #F6FAF4, #E9F2E6)",
  line: "rgba(44, 62, 41, 0.18)", // 札の細い枠
  accent: "127, 174, 100", // 選んだところの色(rgba の中身)
  shadow: "rgba(44, 62, 41, 0.18)",
};

const DARK: typeof LIGHT = {
  bg: "#141A13",
  text: "#DDE8D9",
  wave: "#8DBF73",
  button: "#6FA055",
  screen: "#1E281C",
  frame: "#3A4A36",
  sheet: "#222D20",
  ph: "rgba(221, 232, 217, 0.16)",
  phDark: "rgba(221, 232, 217, 0.24)",
  field: "rgba(221, 232, 217, 0.08)",
  dock: "rgba(221, 232, 217, 0.10)",
  chip: "rgba(221, 232, 217, 0.25)",
  card: "linear-gradient(160deg, #243022, #1B2419)",
  line: "rgba(221, 232, 217, 0.22)",
  accent: "141, 191, 115",
  shadow: "rgba(0, 0, 0, 0.35)",
};

/** いまの配色。動画のいちばん外側で useTheme を呼んで切り替える(書き出しは1本ずつなので混ざらない) */
export const C = { ...LIGHT };
export const useTheme = (dark: boolean) => Object.assign(C, dark ? DARK : LIGHT);
export type GuideProps = { dark: boolean };

// 端末の画面の大きさ。中の部品はこの中の座標で置く
export const PHONE = { w: 440, h: 900, x: (W - 440) / 2, y: 290 };

/** 0→1 を、指定の区間でなめらかに */
export const prog = (frame: number, from: number, to: number) =>
  interpolate(frame, [from, to], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease });

/** 上に固定した見出し。場面の頭で下からふわっと出る */
export const TopCaption: React.FC<{ text: string; still?: boolean }> = ({ text, still }) => {
  const frame = useCurrentFrame();
  const p = still ? 1 : prog(frame, 0, 14);
  return (
    <div
      style={{
        position: "absolute", top: 110, left: 40, right: 40, height: 140,
        display: "flex", alignItems: "center", justifyContent: "center", textAlign: "center", whiteSpace: "pre-line",
        fontFamily: FONT, fontWeight: 700, fontSize: 42, lineHeight: 1.45, color: C.text,
        opacity: p, transform: `translateY(${(1 - p) * 60}px)`,
      }}
    >
      {text}
    </div>
  );
};

/** 端末の枠。中身は子に描く */
export const Phone: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <div
    style={{
      position: "absolute", left: PHONE.x, top: PHONE.y, width: PHONE.w, height: PHONE.h,
      borderRadius: 70, overflow: "hidden", background: C.screen,
      boxShadow: `0 0 0 10px ${C.frame}, 0 30px 70px ${C.shadow}`,
    }}
  >
    {children}
    {/* 上の島 */}
    <div style={{ position: "absolute", top: 18, left: PHONE.w / 2 - 60, width: 120, height: 34, borderRadius: 17, background: "#050b18" }} />
  </div>
);

export const Scene: React.FC<{ caption: string; still?: boolean; children: React.ReactNode }> = ({ caption, still, children }) => (
  <AbsoluteFill style={{ background: C.bg, fontFamily: FONT }}>
    <TopCaption text={caption} still={still} />
    <Phone>{children}</Phone>
  </AbsoluteFill>
);

// ---- ホーム画面 ----

const COLS = 4;
const ICON = 72;
export const iconPos = (i: number) => {
  const gapX = (PHONE.w - 40 * 2 - ICON * COLS) / (COLS - 1);
  return { x: 40 + (i % COLS) * (ICON + gapX), y: 110 + Math.floor(i / COLS) * 112 };
};

/** パキラの水やりのアイコン(アプリのアイコンの絵) */
export const AppIcon: React.FC<{ size: number }> = ({ size }) => (
  <Img
    src={staticFile("icon.png")}
    style={{ width: size, height: size, borderRadius: size * 0.23, boxShadow: `inset 0 0 0 1px ${C.line}` }}
  />
);

/** アイコンの並び。jiggle を渡すと編集中のように揺れる */
export const HomeGrid: React.FC<{ jiggle?: number; hide?: number[] }> = ({ jiggle = 0, hide = [] }) => {
  const frame = useCurrentFrame();
  return (
    <>
      {Array.from({ length: 12 }).map((_, i) => {
        if (hide.includes(i)) return null;
        const { x, y } = iconPos(i);
        const r = jiggle * Math.sin(frame * 0.9 + i * 1.7) * 2.2;
        return (
          <div key={i} style={{ position: "absolute", left: x, top: y, transform: `rotate(${r}deg)` }}>
            {i === 11 ? <AppIcon size={ICON} /> : <div style={{ width: ICON, height: ICON, borderRadius: 17, background: C.ph }} />}
          </div>
        );
      })}
      {/* ドック */}
      <div style={{ position: "absolute", left: 24, right: 24, bottom: 24, height: 104, borderRadius: 40, background: C.dock }} />
    </>
  );
};

/** 文字の代わりの横棒 */
export const Bar: React.FC<{ w: number; h?: number; dark?: boolean }> = ({ w, h = 14, dark }) => (
  <div style={{ width: w, height: h, borderRadius: h / 2, background: dark ? C.phDark : C.ph }} />
);

/** 下から出てくる白いシート */
export const Sheet: React.FC<{ enter: number; top?: number; children: React.ReactNode }> = ({ enter, top = 130, children }) => (
  <>
    <div style={{ position: "absolute", inset: 0, background: "rgba(0, 0, 0, 0.35)", opacity: enter }} />
    <div
      style={{
        position: "absolute", left: 0, right: 0, top, bottom: 0, borderRadius: "44px 44px 0 0", background: C.sheet,
        transform: `translateY(${(1 - enter) * (PHONE.h - top)}px)`, padding: "36px 28px",
        boxShadow: `0 -10px 30px ${C.shadow}`,
      }}
    >
      {children}
    </div>
  </>
);

/** 緑の丸ボタン */
export const Pill: React.FC<{ text: string; pressed?: number; style?: React.CSSProperties }> = ({ text, pressed = 0, style }) => (
  <div
    style={{
      height: 64, borderRadius: 32, background: C.button, color: "#fff", fontFamily: FONT, fontWeight: 700, fontSize: 24,
      display: "flex", alignItems: "center", justifyContent: "center", transform: `scale(${1 - pressed * 0.05})`, ...style,
    }}
  >
    {text}
  </div>
);

// ---- 指の動き(タップする場面だけ) ----

/** 指先の丸。center から target へ1本の線で動き、tapAt で押す */
export const Pointer: React.FC<{ path: { x: number; y: number; at: number }[]; out: number }> = ({ path, out }) => {
  const frame = useCurrentFrame();
  const start = path[0].at;
  const opacity = Math.min(prog(frame, start, start + 10), 1 - prog(frame, out, out + 10));
  let x = path[0].x;
  let y = path[0].y;
  for (let i = 1; i < path.length; i++) {
    const p = prog(frame, path[i - 1].at, path[i].at);
    x = x + (path[i].x - x) * p;
    y = y + (path[i].y - y) * p;
  }
  return (
    <div
      style={{
        position: "absolute", left: x - 32, top: y - 32, width: 64, height: 64, borderRadius: "50%",
        background: "rgba(15, 23, 42, 0.42)", border: "4px solid #fff", boxShadow: "0 6px 18px rgba(0,0,0,0.25)", opacity,
      }}
    />
  );
};

/** 押した瞬間の波紋。hold を渡すと長押しのようにゆっくり広がる */
export const TapDot: React.FC<{ x: number; y: number; tapAt: number; hold?: number }> = ({ x, y, tapAt, hold = 0 }) => {
  const frame = useCurrentFrame();
  const len = 18 + hold;
  const t = interpolate(frame, [tapAt, tapAt + len], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  if (frame < tapAt || t >= 1) return null;
  const s = 0.4 + t * 1.4;
  return (
    <div
      style={{
        position: "absolute", left: x - 55, top: y - 55, width: 110, height: 110, borderRadius: "50%",
        border: `6px solid ${C.wave}`, transform: `scale(${s})`, opacity: 1 - t,
      }}
    />
  );
};

/** 説明だけの場面で、見てほしいところを光らせる */
export const GlowRing: React.FC<{ x: number; y: number; w: number; h: number; r: number; startAt: number }> = ({ x, y, w, h, r, startAt }) => {
  const frame = useCurrentFrame();
  const t = (frame - startAt) / 36;
  if (t < 0) return null;
  const pulse = 0.5 + 0.5 * Math.sin(t * Math.PI * 2);
  return (
    <div
      style={{
        position: "absolute", left: x - 8, top: y - 8, width: w + 16, height: h + 16, borderRadius: r + 8,
        boxShadow: `0 0 0 ${4 + pulse * 6}px rgba(${C.accent},${0.3 + pulse * 0.3})`, opacity: prog(frame, startAt, startAt + 12),
      }}
    />
  );
};
