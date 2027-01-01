import localUnitTest from './LocalUnit.test';
import handleGeometryTest from './HandleGeometry.test';
import selectionDragTest from './SelectionDrag.test';
import selectionLiftTest from './SelectionLift.test';

export default function testsuite() {
  localUnitTest();
  handleGeometryTest();
  selectionDragTest();
  selectionLiftTest();
}
