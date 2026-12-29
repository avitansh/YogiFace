// Copyright (c) 2026 Aviamitech. All rights reserved.
import Toybox.Application;
import Toybox.WatchUi;

class YogiFaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new YogiFaceView()];
    }

    // On-watch menu, because phone settings are unavailable for USB-installed faces
    function getSettingsView() {
        return [buildSettingsMenu(), new SettingsDelegate()];
    }
}
