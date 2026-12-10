// @file 成绩记录服务：最近 N 局 + 各难度最佳用时
// 纯逻辑（截断、最佳值）单独抽成静态函数，方便无存储环境下测试
import { LogUtil, StorageUtil } from 'commons';
import { GameRecord } from './model/GameRecord';

const KEY_LIST: string = 'record_list';
const KEY_BEST_PREFIX: string = 'record_best_';
const MAX_RECORDS: number = 50;

export class RecordService {
  /** 截断到最多 MAX_RECORDS 条（保留最新的） */
  static trimmed(list: GameRecord[]): GameRecord[] {
    const out: GameRecord[] = [];
    for (let i = 0; i < list.length && i < MAX_RECORDS; i++) {
      out.push(list[i]);
    }
    return out;
  }

  /** 计算新的最佳用时：只有胜利才参与，无记录(-1)或更快则更新 */
  static betterBest(current: number, candidate: number, won: boolean): number {
    if (!won) {
      return current;
    }
    if (current < 0 || candidate < current) {
      return candidate;
    }
    return current;
  }

  static async save(record: GameRecord): Promise<void> {
    try {
      const storage = StorageUtil.getInstance();
      const list = await RecordService.list();
      list.unshift(record);
      await storage.putJson(KEY_LIST, RecordService.trimmed(list));
      const bestKey = `${KEY_BEST_PREFIX}${record.difficulty}`;
      const current = await storage.getNumber(bestKey, -1);
      const next = RecordService.betterBest(current, record.seconds, record.won);
      if (next !== current) {
        await storage.putNumber(bestKey, next);
      }
    } catch (e) {
      LogUtil.error(`保存成绩失败: ${e}`);
    }
  }

  static async list(): Promise<GameRecord[]> {
    try {
      const raw = await StorageUtil.getInstance().getJson<GameRecord[]>(KEY_LIST, []);
      const out: GameRecord[] = [];
      for (const item of raw) {
        out.push(GameRecord.hydrate(item));
      }
      return RecordService.trimmed(out);
    } catch (e) {
      LogUtil.warn(`读取成绩失败: ${e}`);
      return [];
    }
  }

  /** 该难度最佳用时；无记录返回 -1 */
  static async bestSeconds(difficulty: number): Promise<number> {
    try {
      return await StorageUtil.getInstance().getNumber(`${KEY_BEST_PREFIX}${difficulty}`, -1);
    } catch (e) {
      return -1;
    }
  }

  static async clear(): Promise<void> {
    try {
      await StorageUtil.getInstance().remove(KEY_LIST);
    } catch (e) {
      LogUtil.warn(`清空成绩失败: ${e}`);
    }
  }
}
