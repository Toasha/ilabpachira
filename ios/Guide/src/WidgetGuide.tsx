// ホーム画面にパキラの水やりのウィジェットを置くまで(5場面・15秒・くり返し再生)
import React from "react";
import { AbsoluteFill, Sequence, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { AppIcon, Bar, BEAT, C, FONT, GlowRing, GuideProps, HomeGrid, Pill, Pointer, prog, Scene, Sheet, TapDot, useTheme } from "./parts";

/** デフォルメしたウィジェット。上に日付の代わりの横棒、下に葉水と土の札。done(0〜1)で葉水の札が緑に満ちる */
const PachiraWidget: React.FC<{ w: number; h: number; done?: number }> = ({ w, h, done = 0 }) => {
  const pad = w * 0.11;
  return (
    <div
      style={{
        width: w, height: h, borderRadius: w * 0.18, background: C.card,
        boxShadow: `0 10px 26px ${C.shadow}`, padding: pad, display: "flex", flexDirection: "column", gap: w * 0.055,
      }}
    >
      <Bar w={w * 0.42} h={w * 0.07} />
      {[0, 1].map((i) => {
        const fill = i === 0 ? done : 0;
        return (
          <div
            key={i}
            style={{
              flex: 1, borderRadius: 999, position: "relative", display: "flex", alignItems: "center",
              gap: w * 0.04, padding: `0 ${w * 0.06}px`, border: `2px solid ${C.line}`,
            }}
          >
            <div style={{ position: "absolute", inset: -2, borderRadius: 999, background: C.button, opacity: fill }} />
            {/* 葉と鉢の印の代わりの丸、名前の代わりの横棒、右の輪 */}
            <div style={{ position: "relative", width: w * 0.09, height: w * 0.09, borderRadius: "50%", background: fill > 0.5 ? "#fff" : C.button }} />
            <div style={{ position: "relative", flex: 1 }}>
              <Bar w={i ? w * 0.36 : w * 0.2} h={w * 0.055} dark={fill > 0.5} />
            </div>
            <div
              style={{
                position: "relative", width: w * 0.09, height: w * 0.09, borderRadius: "50%",
                border: `2px solid ${fill > 0.5 ? "#fff" : C.line}`, background: fill > 0.5 ? "#fff" : "transparent",
              }}
            />
          </div>
        );
      })}
    </div>
  );
};

// 1. 何もないところを長押し
const LongPress: React.FC = () => {
  const frame = useCurrentFrame();
  const jiggle = prog(frame, 55, 62);
  return (
    <Scene caption="何もないところを長押し">
      <HomeGrid jiggle={jiggle} />
      <TapDot x={220} y={640} tapAt={36} hold={24} />
      <Pointer path={[{ x: 220, y: 500, at: 6 }, { x: 220, y: 640, at: 34 }]} out={70} />
    </Scene>
  );
};

// 2. 左上のボタンから「ウィジェットを追加」
const Menu: React.FC = () => {
  const frame = useCurrentFrame();
  const open = prog(frame, 34, 46);
  const picked = prog(frame, 68, 72);
  return (
    <Scene caption={"左上のボタンから\n「ウィジェットを追加」"}>
      <HomeGrid jiggle={1} />
      <div style={{ position: "absolute", left: 28, top: 22, width: 76, height: 34, borderRadius: 17, background: C.chip }} />
      <div
        style={{
          position: "absolute", left: 28, top: 70, width: 300, borderRadius: 30, background: C.sheet,
          boxShadow: `0 16px 40px ${C.shadow}`, padding: "14px 0", transformOrigin: "top left",
          transform: `scale(${0.85 + open * 0.15})`, opacity: open,
        }}
      >
        <div style={{ margin: "0 10px", padding: "14px 18px", borderRadius: 20, fontFamily: FONT, fontWeight: 700, fontSize: 24, color: C.text, background: `rgba(${C.accent},${0.25 * picked})` }}>
          ウィジェットを追加
        </div>
        {[150, 120, 140].map((w) => (
          <div key={w} style={{ padding: "18px 28px" }}><Bar w={w} /></div>
        ))}
      </div>
      <TapDot x={66} y={39} tapAt={30} />
      <TapDot x={150} y={114} tapAt={68} />
      <Pointer path={[{ x: 200, y: 260, at: 6 }, { x: 66, y: 39, at: 28 }, { x: 66, y: 39, at: 50 }, { x: 150, y: 114, at: 66 }]} out={78} />
    </Scene>
  );
};

// 3. 一覧から「パキラの水やり」を選ぶ
const ROW_Y = 130 + 36 + 82 + 2 * 88 + 44;
const Pick: React.FC = () => {
  const frame = useCurrentFrame();
  const enter = prog(frame, 0, 16);
  const picked = prog(frame, 52, 56);
  return (
    <Scene caption="「パキラの水やり」を選ぶ">
      <HomeGrid jiggle={1} />
      <Sheet enter={enter}>
        <div style={{ height: 52, borderRadius: 26, background: C.field, marginBottom: 30 }} />
        {[0, 1, 2, 3].map((i) => (
          <div
            key={i}
            style={{
              display: "flex", alignItems: "center", gap: 18, padding: "14px 12px", borderRadius: 22,
              background: i === 2 ? `rgba(${C.accent},${0.25 * picked})` : "transparent",
            }}
          >
            {i === 2 ? <AppIcon size={60} /> : <div style={{ width: 60, height: 60, borderRadius: 14, background: C.ph }} />}
            {i === 2 ? <span style={{ fontFamily: FONT, fontWeight: 700, fontSize: 26, color: C.text }}>パキラの水やり</span> : <Bar w={[130, 100, 0, 150][i]} />}
          </div>
        ))}
      </Sheet>
      <TapDot x={140} y={ROW_Y} tapAt={52} />
      <Pointer path={[{ x: 220, y: 520, at: 18 }, { x: 140, y: ROW_Y, at: 50 }]} out={64} />
    </Scene>
  );
};

// 4. 大きさを選んで追加
const ADD_Y = 130 + 36 + 84 + 300 + 62 + 32;
const Size: React.FC = () => {
  const frame = useCurrentFrame();
  const pressed = prog(frame, 60, 63) - prog(frame, 66, 72);
  return (
    <Scene caption="大きさを選んで追加">
      <HomeGrid jiggle={1} />
      <Sheet enter={1}>
        <div style={{ display: "flex", alignItems: "center", gap: 14, marginBottom: 40 }}>
          <AppIcon size={44} />
          <span style={{ fontFamily: FONT, fontWeight: 700, fontSize: 26, color: C.text }}>パキラの水やり</span>
        </div>
        <div style={{ height: 300, position: "relative", overflow: "hidden" }}>
          <div style={{ position: "absolute", left: 92, top: 20 }}>
            <PachiraWidget w={200} h={200} />
          </div>
        </div>
        <div style={{ display: "flex", justifyContent: "center", gap: 10, margin: "10px 0 40px" }}>
          {[0, 1].map((i) => (
            <div key={i} style={{ width: 12, height: 12, borderRadius: 6, background: i === 0 ? C.text : C.ph }} />
          ))}
        </div>
        <Pill text="ウィジェットを追加" pressed={pressed} />
      </Sheet>
      <TapDot x={220} y={ADD_Y} tapAt={62} />
      <Pointer path={[{ x: 220, y: 420, at: 34 }, { x: 220, y: ADD_Y, at: 60 }]} out={74} />
    </Scene>
  );
};

// 5. 置けた。押すだけで記録できる
const WX = 40;
const WY = 100;
const WS = 176;
const Done: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const s = spring({ frame: frame - 6, fps, config: { damping: 12 } });
  const done = prog(frame, 52, 60);
  // 葉水の札のまん中(ウィジェットの中の座標から出す)
  const pad = WS * 0.11;
  const head = WS * 0.07 + WS * 0.055;
  const pillH = (WS - pad * 2 - head - WS * 0.055) / 2;
  const tapX = WX + WS / 2;
  const tapY = WY + pad + head + pillH / 2;
  return (
    <Scene caption="押すだけで記録できる">
      <HomeGrid hide={[0, 1, 4, 5]} />
      <div style={{ position: "absolute", left: WX, top: WY, transform: `scale(${0.6 + s * 0.4})`, opacity: Math.min(1, s * 1.5), transformOrigin: "center" }}>
        <PachiraWidget w={WS} h={WS} done={done} />
      </div>
      <GlowRing x={WX} y={WY} w={WS} h={WS} r={WS * 0.18} startAt={66} />
      <TapDot x={tapX} y={tapY} tapAt={50} />
      <Pointer path={[{ x: 260, y: 420, at: 24 }, { x: tapX, y: tapY, at: 48 }]} out={62} />
    </Scene>
  );
};

export const WidgetGuide: React.FC<GuideProps> = ({ dark }) => {
  useTheme(dark);
  return (
    <AbsoluteFill style={{ background: C.bg }}>
      {[LongPress, Menu, Pick, Size, Done].map((Beat, i) => (
        <Sequence key={i} from={i * BEAT} durationInFrames={BEAT}>
          <Beat />
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};

export const WIDGET_FRAMES = BEAT * 5;
