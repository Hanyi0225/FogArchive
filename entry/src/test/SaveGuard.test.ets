/**
 * 存档守卫的单元测试：用内存桩对象（FakeSavePort）替换 RDB 端口，
 * 验证“正常往返、损坏档回退、写入异常被兜住”三种情况。
 */
import { describe, it, expect } from '@ohos/hypium';
import { Snapshot, LoadResult } from '../main/ets/model/Models';
import { SavePort, SaveGuard, GuardResult } from '../main/ets/domain/SaveGuard';

/** 打桩对象：用内存表冒充 RDB，可按开关返回损坏档或抛出写入异常 */
class FakeSavePort implements SavePort {
  private slots: Record<string, string> = {};
  damagedNext: boolean = false;
  saveShouldThrow: boolean = false;

  async load(slotId: number): Promise<LoadResult> {
    if (this.damagedNext) {
      return new LoadResult(Snapshot.blank(), true, '存档解析失败');
    }
    const key: string = '' + slotId;
    const text: string | undefined = this.slots[key];
    if (text === undefined) {
      return new LoadResult(Snapshot.blank(), false, '该档位为空');
    }
    return Snapshot.fromJson(text);
  }

  async save(slotId: number, snap: Snapshot): Promise<boolean> {
    if (this.saveShouldThrow) {
      throw new Error('mock: rdb insert failed');
    }
    this.slots['' + slotId] = snap.toJson();
    return true;
  }
}

export default function saveGuardTest() {
  describe('SaveGuardMockTest', () => {
    // 正常用例：桩对象写入后读回，进度与线索一致
    it('normal_mockPortRoundTrip', 0, async (done: Function) => {
      const port: FakeSavePort = new FakeSavePort();
      const snap: Snapshot = Snapshot.blank();
      snap.phase = 3;
      snap.sceneId = 'S2';
      snap.clueIds = ['C1', 'C3'];
      snap.visited = ['N01', 'N02', 'N03'];
      const wrote: boolean = await SaveGuard.write(port, 2, snap);
      expect(wrote).assertTrue();

      const guarded: GuardResult = await SaveGuard.readOrBlank(port, 2);
      expect(guarded.ok).assertTrue();
      expect(guarded.snapshot.clueIds.length).assertEqual(2);
      expect(guarded.snapshot.sceneId).assertEqual('S2');
      expect(guarded.message.includes('已从档位 2 恢复')).assertTrue();
      done();
    });

    // 异常用例：桩对象返回损坏档时，守卫回退空档并给出提示，不抛异常
    it('exception_mockDamagedFallback', 0, async (done: Function) => {
      const port: FakeSavePort = new FakeSavePort();
      port.damagedNext = true;
      const guarded: GuardResult = await SaveGuard.readOrBlank(port, 3);
      expect(guarded.ok).assertFalse();
      expect(guarded.snapshot.visited.length).assertEqual(0);
      expect(guarded.snapshot.clueIds.length).assertEqual(0);
      expect(guarded.message.includes('已按空档处理')).assertTrue();
      done();
    });

    // 异常用例：桩对象写入抛异常时，守卫折算为 false，调用方不会崩溃
    it('exception_mockSaveFailure', 0, async (done: Function) => {
      const port: FakeSavePort = new FakeSavePort();
      port.saveShouldThrow = true;
      const wrote: boolean = await SaveGuard.write(port, 1, Snapshot.blank());
      expect(wrote).assertFalse();
      done();
    });
  });
}
