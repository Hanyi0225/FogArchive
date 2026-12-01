/**
 * 存档守卫：把“存档从哪儿读写”抽象成一个可替换的端口（SavePort），
 * 页面只依赖抽象，不直接依赖 RDB；单元测试用内存桩对象替换端口即可验证失败分支。
 */
import { LoadResult, Snapshot } from '../model/Models';

/** 存档端口：真实实现接 RDB，测试实现用内存 Map 打桩 */
export interface SavePort {
  load(slotId: number): Promise<LoadResult>;
  save(slotId: number, snap: Snapshot): Promise<boolean>;
}

/** 读取结果：ok 表示可用，snapshot 为最终交给页面的快照，message 为提示文案 */
export class GuardResult {
  ok: boolean;
  snapshot: Snapshot;
  message: string;

  constructor(ok: boolean, snapshot: Snapshot, message: string) {
    this.ok = ok;
    this.snapshot = snapshot;
    this.message = message;
  }
}

export class SaveGuard {
  /** 读取存档：损坏档、空档、端口异常统一回退空档并给出提示，不向上抛异常 */
  static async readOrBlank(port: SavePort, slotId: number): Promise<GuardResult> {
    try {
      const loaded: LoadResult = await port.load(slotId);
      if (loaded.damaged) {
        return new GuardResult(false, Snapshot.blank(),
          '存档损坏：' + loaded.message + '，已按空档处理');
      }
      if (loaded.snapshot.visited.length === 0) {
        return new GuardResult(false, loaded.snapshot, '档位 ' + slotId + ' 为空');
      }
      return new GuardResult(true, loaded.snapshot, '已从档位 ' + slotId + ' 恢复');
    } catch (err) {
      return new GuardResult(false, Snapshot.blank(), '读取存档失败，已按空档处理');
    }
  }

  /** 写入存档：端口返回失败或抛异常时折算为 false，调用方只提示不崩溃 */
  static async write(port: SavePort, slotId: number, snap: Snapshot): Promise<boolean> {
    try {
      return await port.save(slotId, snap);
    } catch (err) {
      return false;
    }
  }
}
