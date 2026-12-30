// Copyright (c) 2026 Aviamitech. All rights reserved.
import Toybox.Application;
import Toybox.WatchUi;

class YogiFaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
        Config.moveOldChoices();
    }

    // Called when settings are changed on the phone
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }

    function getInitialView() {
        return [new YogiFaceView()];
    }

    // On-watch menu; phone settings are in resources/settings
    function getSettingsView() {
        return [buildSettingsMenu(), new SettingsDelegate()];
    }
}
