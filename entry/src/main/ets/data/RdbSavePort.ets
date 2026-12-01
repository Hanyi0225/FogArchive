/**
 * 存档端口的 RDB 实现：把 SaveRepository 的静态方法适配成 SavePort 接口，
 * 供页面通过 SaveGuard 调用；测试时用内存桩对象替换本实现。
 */
import { SaveRepository } from './SaveRepository';
import { LoadResult, Snapshot } from '../model/Models';
import { SavePort } from '../domain/SaveGuard';

export class RdbSavePort implements SavePort {
  async load(slotId: number): Promise<LoadResult> {
    return await SaveRepository.load(slotId);
  }

  async save(slotId: number, snap: Snapshot): Promise<boolean> {
    await SaveRepository.save(slotId, snap);
    return true;
  }
}
