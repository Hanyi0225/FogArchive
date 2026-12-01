/**
 * 本地单元测试入口：DevEco Studio 中右键 entry/src/test 运行 Local Unit Test。
 */
import storyTest from './StoryEngine.test';
import saveGuardTest from './SaveGuard.test';

export default function testsuite() {
  storyTest();
  saveGuardTest();
}
