import localUnitTest from './LocalUnit.test';
import handleGeometryTest from './HandleGeometry.test';
import selectionDragTest from './SelectionDrag.test';
import selectionLiftTest from './SelectionLift.test';
import paintCatalogTest from './PaintCatalog.test';
import selectionStateTest from './SelectionState.test';
import documentViewportTest from './DocumentViewport.test';
import toolSettingsTest from './ToolSettings.test';
import toolCapabilitiesTest from './ToolCapabilities.test';

export default function testsuite() {
  localUnitTest();
  handleGeometryTest();
  selectionDragTest();
  selectionLiftTest();
  paintCatalogTest();
  selectionStateTest();
  documentViewportTest();
  toolSettingsTest();
  toolCapabilitiesTest();
}
