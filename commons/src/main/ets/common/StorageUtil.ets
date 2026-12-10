// @file 存储工具：基于应用首选项（Preferences）的键值存取，供成绩/设置等模块复用
// key 约定：record_* / theme_* / account_*
import { preferences } from '@kit.ArkData';

const PREFER_FILE: string = 'minesweeper';

export class StorageUtil {
  private static instance: StorageUtil | null = null;
  private pref: preferences.Preferences | null = null;

  private constructor() {
  }

  static getInstance(): StorageUtil {
    if (StorageUtil.instance === null) {
      StorageUtil.instance = new StorageUtil();
    }
    return StorageUtil.instance;
  }

  /** 用 Context 初始化（每个进程仅需一次） */
  async init(context: Context): Promise<void> {
    if (this.pref !== null) {
      return;
    }
    this.pref = await preferences.getPreferences(context, PREFER_FILE);
  }

  async putString(key: string, value: string): Promise<void> {
    if (this.pref === null) {
      return;
    }
    await this.pref.put(key, value);
    await this.pref.flush();
  }

  async getString(key: string, def: string = ''): Promise<string> {
    if (this.pref === null) {
      return def;
    }
    const v = await this.pref.get(key, def);
    return typeof v === 'string' ? v : def;
  }

  async putNumber(key: string, value: number): Promise<void> {
    await this.putString(key, `${value}`);
  }

  async getNumber(key: string, def: number = 0): Promise<number> {
    const s = await this.getString(key, `${def}`);
    const n = Number.parseInt(s);
    return Number.isNaN(n) ? def : n;
  }

  async putJson(key: string, obj: object): Promise<void> {
    await this.putString(key, JSON.stringify(obj));
  }

  async getJson<T>(key: string, def: T): Promise<T> {
    const s = await this.getString(key, '');
    if (s === '') {
      return def;
    }
    try {
      return JSON.parse(s) as T;
    } catch (e) {
      return def;
    }
  }

  async remove(key: string): Promise<void> {
    if (this.pref === null) {
      return;
    }
    await this.pref.delete(key);
    await this.pref.flush();
  }

  async clearAll(): Promise<void> {
    if (this.pref === null) {
      return;
    }
    await this.pref.clear();
    await this.pref.flush();
  }
}
