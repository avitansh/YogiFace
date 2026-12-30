// Copyright (c) 2026 Aviamitech. All rights reserved.
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module Config {
    // Field slots have two-character keys; their colour key adds "c"
    const SLOTS = ["s0", "s1", "s2", "s3", "s8", "s7", "s4", "s5", "s9", "s6"];
    const SLOT_TITLES = ["Top", "Upper 1", "Upper 2", "Upper 3", "Upper 4", "Beside time",
        "Circle", "Lower left", "Lower right", "Bottom"];
    // Order must match the values in Data
    const FIELDS = ["None", "Battery", "Steps", "Calories", "Heart rate", "Altitude",
        "Sunrise", "Sunset", "Temperature", "Second city time", "Floors", "Distance",
        "Body Battery", "Notifications", "Wind speed"];
    // Dark colours, readable on the light backgrounds
    const COLOR_NAMES = ["Blue", "Black", "Green", "Red", "Purple", "Teal",
        "Brown", "Pink"];
    const COLORS = [0x0000AA, 0x000000, 0x005500, 0xAA0000, 0x5500AA, 0x005555,
        0x555500, 0xAA0055];
    const ITEM_COLOR_NAMES = ["Theme", "Blue", "Black", "Green", "Red", "Purple",
        "Teal", "Brown", "Pink"];
    const BACKGROUND_NAMES = ["Light blue", "Light yellow", "Light green",
        "Light pink", "Lavender", "White", "Sky blue"];
    const BACKGROUNDS = [0xAAFFFF, 0xFFFFAA, 0xAAFFAA, 0xFFAAFF, 0xAAAAFF, 0xFFFFFF,
        0x55AAFF];
    const CITIES = ["London", "New York", "India", "Tokyo", "UTC"];
    const GENERAL_KEYS = ["topBg", "midBg", "botBg", "color", "timeColor", "dateColor",
        "city", "secs"];

    // Shared by the phone and watch menus; defaults are in properties.xml
    function get(key) {
        return Application.Properties.getValue(key);
    }

    // Version 1.0.0 kept watch choices in Storage, which the phone cannot see
    function moveOldChoices() {
        for (var i = 0; i < GENERAL_KEYS.size(); i++) {
            moveOldChoice(GENERAL_KEYS[i]);
        }
        for (var i = 0; i < SLOTS.size(); i++) {
            moveOldChoice(SLOTS[i]);
            moveOldChoice(SLOTS[i] + "c");
        }
    }

    function moveOldChoice(key) {
        var value = Application.Storage.getValue(key);
        if (value != null) {
            Application.Properties.setValue(key, value as Number);
            Application.Storage.deleteValue(key);
        }
    }

    // Item colour 0 means "follow the theme"
    function colorOf(key) {
        var index = get(key);
        return index == 0 ? COLORS[get("color")] : COLORS[index - 1];
    }

    function background(key) {
        return BACKGROUNDS[get(key)];
    }

    function choices(key as String) as Array {
        if (key.find("Bg") != null) {
            return BACKGROUND_NAMES;
        }
        if (key.equals("color")) {
            return COLOR_NAMES;
        }
        if (key.equals("city")) {
            return CITIES;
        }
        if (key.equals("secs")) {
            return ["On", "Off"];
        }
        return key.length() == 2 ? FIELDS : ITEM_COLOR_NAMES;
    }

    function name(key) {
        return choices(key)[get(key)];
    }
}

function choiceItem(title, key) {
    return new WatchUi.MenuItem(title, Config.name(key), key, {});
}

function buildSettingsMenu() {
    var menu = new WatchUi.Menu2({:title => "Settings"});
    menu.addItem(choiceItem("Top background", "topBg"));
    menu.addItem(choiceItem("Middle background", "midBg"));
    menu.addItem(choiceItem("Bottom background", "botBg"));
    menu.addItem(choiceItem("Theme colour", "color"));
    for (var i = 0; i < Config.SLOTS.size(); i++) {
        menu.addItem(choiceItem(Config.SLOT_TITLES[i], Config.SLOTS[i]));
    }
    menu.addItem(choiceItem("Time colour", "timeColor"));
    menu.addItem(choiceItem("Date colour", "dateColor"));
    menu.addItem(choiceItem("Second city", "city"));
    menu.addItem(choiceItem("Seconds", "secs"));
    return menu;
}

// The chosen value is shown on every menu item passed in
function openChoices(key, items as Array) {
    var names = Config.choices(key);
    var menu = new WatchUi.Menu2({:title => items[0].getLabel(), :focus => Config.get(key)});
    for (var i = 0; i < names.size(); i++) {
        menu.addItem(new WatchUi.MenuItem(names[i], null, i, {}));
    }
    WatchUi.pushView(menu, new ChoiceDelegate(key, items), WatchUi.SLIDE_LEFT);
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var key = item.getId() as String;
        if (key.length() == 2) {
            var menu = new WatchUi.Menu2({:title => item.getLabel()});
            menu.addItem(choiceItem("Shows", key));
            menu.addItem(choiceItem("Colour", key + "c"));
            WatchUi.pushView(menu, new FieldDelegate(item), WatchUi.SLIDE_LEFT);
        } else {
            openChoices(key, [item]);
        }
    }
}

class FieldDelegate extends WatchUi.Menu2InputDelegate {
    private var _parent;

    function initialize(parent) {
        Menu2InputDelegate.initialize();
        _parent = parent;
    }

    function onSelect(item) {
        var key = item.getId() as String;
        openChoices(key, key.length() == 2 ? [item, _parent] : [item]);
    }
}

class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var _key;
    private var _items as Array;

    function initialize(key, items as Array) {
        Menu2InputDelegate.initialize();
        _key = key;
        _items = items;
    }

    function onSelect(item) {
        Application.Properties.setValue(_key, item.getId() as Number);
        for (var i = 0; i < _items.size(); i++) {
            _items[i].setSubLabel(Config.name(_key));
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
