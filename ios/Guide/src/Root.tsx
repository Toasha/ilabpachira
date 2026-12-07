import { Composition } from "remotion";
import { H, W } from "./parts";
import { WIDGET_FRAMES, WidgetGuide } from "./WidgetGuide";

// アプリの右上のボタンから流す、ウィジェットの置き方の動画。
// 明るい版と暗い版。アプリが端末の表示モードに合わせて選ぶ
export const RemotionRoot: React.FC = () => (
  <>
    <Composition id="WidgetGuide" component={WidgetGuide} durationInFrames={WIDGET_FRAMES} fps={30} width={W} height={H} defaultProps={{ dark: false }} />
    <Composition id="WidgetGuideDark" component={WidgetGuide} durationInFrames={WIDGET_FRAMES} fps={30} width={W} height={H} defaultProps={{ dark: true }} />
  </>
);
