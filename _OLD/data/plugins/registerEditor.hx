import funkin.ui.debug.editors.EditorPicker;
import funkin.ui.debug.editors.EditorTreeMenu;

// Register the Modchart Events Editor.
// The selection screen itself is provided by the addon's
// assets/shared/data/states/ModchartEditorSelection.hx state script.
EditorPicker.registerEditorSimple("Modchart Events Editor", "modchart-editor", EditorTreeMenu, "ModchartEditorSelection");