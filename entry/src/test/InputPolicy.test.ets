import { describe, it, expect } from '@ohos/hypium';
import { DeviceUtil } from 'commons';

// 主操作决策表：(isMouseDevice, fromTouchChannel, toolIsFlag) -> 是否翻开
// 关键不变量：触摸通道结果只由 toolIsFlag 决定，isMouseDevice 翻转（宽度跨越 840vp）不改变触摸行为
const CASE_MOUSE_DEVICE: boolean[] = [true, true, false, false, true, true, false, false];
const CASE_FROM_TOUCH: boolean[] = [true, true, true, true, false, false, false, false];
const CASE_TOOL_FLAG: boolean[] = [true, false, true, false, true, false, true, false];
const CASE_EXPECT_REVEAL: boolean[] = [false, true, false, true, true, true, false, true];

export default function inputPolicyTest() {
  describe('InputPolicyDecision', () => {
    it('should_follow_decision_table_for_both_channels_and_tools', 0, () => {
      for (let i = 0; i < CASE_MOUSE_DEVICE.length; i++) {
        const actual = DeviceUtil.primaryReveals(CASE_MOUSE_DEVICE[i], CASE_FROM_TOUCH[i], CASE_TOOL_FLAG[i]);
        expect(actual).assertEqual(CASE_EXPECT_REVEAL[i]);
      }
    });

    it('should_never_reveal_on_touch_when_flag_tool_selected', 0, () => {
      expect(DeviceUtil.primaryReveals(true, true, true)).assertFalse();
      expect(DeviceUtil.primaryReveals(false, true, true)).assertFalse();
    });

    it('should_keep_touch_behavior_stable_across_mouse_device_boundary', 0, () => {
      expect(DeviceUtil.primaryReveals(true, true, false))
        .assertEqual(DeviceUtil.primaryReveals(false, true, false));
      expect(DeviceUtil.primaryReveals(true, true, true))
        .assertEqual(DeviceUtil.primaryReveals(false, true, true));
    });
  });
}
