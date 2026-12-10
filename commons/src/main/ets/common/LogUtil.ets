// @file 日志工具：统一封装 hilog，集中管理 domain / tag / 级别开关
// 用法：LogUtil.info('新局开始'); LogUtil.error(`异常: ${e}`);
import { hilog } from '@kit.PerformanceAnalysisKit';

/** 日志级别（数值越小越详细） */
export enum LogLevel {
  DEBUG = 0,
  INFO = 1,
  WARN = 2,
  ERROR = 3,
  NONE = 4
}

const LOG_DOMAIN: number = 0x0A1B;
const DEFAULT_TAG: string = 'MineSweeper';

export class LogUtil {
  private static tag: string = DEFAULT_TAG;
  private static minLevel: LogLevel = LogLevel.DEBUG;

  /** 设置日志 tag，便于按模块过滤（如 'GameCore' / 'Record'） */
  static setTag(tag: string): void {
    LogUtil.tag = tag;
  }

  static getTag(): string {
    return LogUtil.tag;
  }

  /** 设置最低输出级别；release 可设为 LogLevel.NONE 完全关闭 */
  static setMinLevel(level: LogLevel): void {
    LogUtil.minLevel = level;
  }

  private static enabled(level: LogLevel): boolean {
    return level >= LogUtil.minLevel;
  }

  static debug(msg: string): void {
    if (LogUtil.enabled(LogLevel.DEBUG)) {
      hilog.debug(LOG_DOMAIN, LogUtil.tag, '%{public}s', msg);
    }
  }

  static info(msg: string): void {
    if (LogUtil.enabled(LogLevel.INFO)) {
      hilog.info(LOG_DOMAIN, LogUtil.tag, '%{public}s', msg);
    }
  }

  static warn(msg: string): void {
    if (LogUtil.enabled(LogLevel.WARN)) {
      hilog.warn(LOG_DOMAIN, LogUtil.tag, '%{public}s', msg);
    }
  }

  static error(msg: string): void {
    if (LogUtil.enabled(LogLevel.ERROR)) {
      hilog.error(LOG_DOMAIN, LogUtil.tag, '%{public}s', msg);
    }
  }
}
