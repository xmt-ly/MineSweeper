import localUnitTest from './LocalUnit.test';
import gameViewModelTest from './GameViewModel.test';
import inputPolicyTest from './InputPolicy.test';

export default function testsuite() {
  localUnitTest();
  gameViewModelTest();
  inputPolicyTest();
}
