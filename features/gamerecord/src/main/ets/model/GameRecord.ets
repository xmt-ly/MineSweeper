// @file 单局成绩记录
export class GameRecord {
  /** 难度等级（与 Index 的 difficulty 一致：1基础 2中级 3专家 4满屏 5自定义） */
  difficulty: number = 1;
  rows: number = 9;
  cols: number = 9;
  mines: number = 10;
  /** 用时（秒） */
  seconds: number = 0;
  won: boolean = false;
  /** 结束时间戳（ms） */
  at: number = 0;
  player: string = '';

  /** 从 JSON 反序列化出来的裸对象还原成真正的实例 */
  static hydrate(raw: GameRecord): GameRecord {
    const r = new GameRecord();
    r.difficulty = raw.difficulty !== undefined ? raw.difficulty : 1;
    r.rows = raw.rows !== undefined ? raw.rows : 9;
    r.cols = raw.cols !== undefined ? raw.cols : 9;
    r.mines = raw.mines !== undefined ? raw.mines : 10;
    r.seconds = raw.seconds !== undefined ? raw.seconds : 0;
    r.won = raw.won !== undefined ? raw.won : false;
    r.at = raw.at !== undefined ? raw.at : 0;
    r.player = raw.player !== undefined ? raw.player : '';
    return r;
  }
}
