/**
 * 设备工具类：按屏幕宽度断点判定设备类型（参考 HCIP 骨架的实现）
 * 用法：DeviceUtil.isMouseDevice() → 是否 2in1/PC 这类有鼠标的设备
 */
import { display } from '@kit.ArkUI';
import { DeviceType, BREAKPOINT_SMALL, BREAKPOINT_MEDIUM } from './Constants';
import { LogUtil } from './LogUtil';

/** 兜底宽度(vp)，取不到屏幕信息时使用 */
const DEFAULT_WIDTH_VP: number = 360;

export class DeviceUtil {
  /** 屏幕宽度(vp)，取不到返回兜底值 */
  static getWindowWidthVp(): number {
    try {
      const info = display.getDefaultDisplaySync();
      if (info.width <= 0) {
        LogUtil.warn(`屏幕宽度异常(${info.width})，使用兜底 ${DEFAULT_WIDTH_VP}vp`);
        return DEFAULT_WIDTH_VP;
      }
      return px2vp(info.width);
    } catch (e) {
      LogUtil.error(`获取屏幕宽度失败，使用兜底 ${DEFAULT_WIDTH_VP}vp`);
      return DEFAULT_WIDTH_VP;
    }
  }

  /** 按宽度判定设备类型：<600 phone，600~840 tablet，>=840 2in1 */
  static resolveDeviceType(widthVp: number): DeviceType {
    if (widthVp < BREAKPOINT_SMALL) {
      return 'phone';
    }
    if (widthVp < BREAKPOINT_MEDIUM) {
      return 'tablet';
    }
    return '2in1';
  }

  /** 是否走鼠标交互模型（左键翻开 / 右键插旗），否则走触摸模型（点按 + 长按） */
  static isMouseDevice(): boolean {
    return DeviceUtil.resolveDeviceType(DeviceUtil.getWindowWidthVp()) === '2in1';
  }
}
