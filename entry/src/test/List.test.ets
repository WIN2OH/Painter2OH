import localUnitTest from './LocalUnit.test';
import handleGeometryTest from './HandleGeometry.test';
import selectionDragTest from './SelectionDrag.test';

export default function testsuite() {
  localUnitTest();
  handleGeometryTest();
  selectionDragTest();
}
