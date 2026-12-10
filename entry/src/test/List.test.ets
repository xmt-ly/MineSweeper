import localUnitTest from './LocalUnit.test';
import gameViewModelTest from './GameViewModel.test';

export default function testsuite() {
  localUnitTest();
  gameViewModelTest();
}
