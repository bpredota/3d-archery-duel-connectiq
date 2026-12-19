import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class RoundDelegate extends WatchUi.BehaviorDelegate {
    private var _round as Round;
    private var _rec as Recorder = new Recorder();
    private var _link as AntLink?; // keeps the ANT channel from being garbage collected

    function initialize(round as Round) {
        BehaviorDelegate.initialize();
        _round = round;
        var saved = Storage.getValue("duel") as Array<Number>?;
        if (saved != null) {
            startDuel(saved[0], saved[1]);
        }
    }

    function onSelect() as Boolean {
        var d = _round.duel;
        if (_round.done) {
            System.exit();
        } else if (d != null && d.finished) {
            complete(true);
        } else if (_round.pegSet) {
            WatchUi.pushView(hitMenu(-1), new MenuDelegate(self, :hit, -1), WatchUi.SLIDE_UP);
        } else {
            markPeg();
        }
        return true;
    }

    function onMenu() as Boolean {
        var d = _round.duel;
        if (_round.done || (d != null && d.finished)) {
            return true;
        }
        var m = new WatchUi.Menu2({:title => tr(Rez.Strings.MenuTitle)});
        if (_round.hits.size() > 0) {
            m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.Correct), null, :correct, null));
        }
        m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.PegColor), pegName(_round.pegColor), :color, null));
        if (d == null && _rec.session == null && _round.hits.size() == 0) {
            m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.DuelHost), null, :host, null));
            m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.DuelJoin), null, :join, null));
        }
        if (WatchUi has :TextPicker) {
            m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.Name), myName(), :name, null));
        }
        m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.History), null, :history, null));
        if (_round.hits.size() == 0) {
            m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.ServerConnect), Storage.getValue("token") == null ? null : tr(Rez.Strings.Connected), :pair, null));
        }
        m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.Finish), null, :finish, null));
        m.addItem(new WatchUi.MenuItem(tr(Rez.Strings.Discard), null, :discard, null));
        WatchUi.pushView(m, new MenuDelegate(self, :main, 0), WatchUi.SLIDE_UP);
        return true;
    }

    function onBack() as Boolean {
        return !_round.done && (_round.hits.size() > 0 || _round.pegSet || _round.duel != null);
    }

    function onMenuItem(kind as Symbol, index as Number, id as Object?) as Void {
        if (kind == :hit) {
            enterHit(index, id as Number);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else if (kind == :color) {
            _round.pegColor = id as Number;
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else if (kind == :correct) {
            WatchUi.switchToView(hitMenu(id as Number), new MenuDelegate(self, :hit, id as Number), WatchUi.SLIDE_LEFT);
        } else if (id == :correct) {
            WatchUi.switchToView(correctionMenu(), new MenuDelegate(self, :correct, 0), WatchUi.SLIDE_LEFT);
        } else if (id == :color) {
            WatchUi.switchToView(colorMenu(), new MenuDelegate(self, :color, 0), WatchUi.SLIDE_LEFT);
        } else if (id == :host) {
            Math.srand(System.getTimer());
            startDuel(0, 1000 + Math.rand() % 9000);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else if (id == :join) {
            var v = new CodeView();
            WatchUi.switchToView(v, new CodeDelegate(v, self), WatchUi.SLIDE_LEFT);
        } else if (id == :history) {
            var v = new HistoryView();
            WatchUi.switchToView(v, new HistoryDelegate(v), WatchUi.SLIDE_LEFT);
        } else if (id == :pair) {
            WatchUi.switchToView(new PairView(), new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
        } else if (id == :name) {
            WatchUi.switchToView(new WatchUi.TextPicker(myName()), new NameDelegate(), WatchUi.SLIDE_LEFT);
        } else if (id == :discard) {
            WatchUi.switchToView(new WatchUi.Confirmation(tr(Rez.Strings.DiscardQ)), new ConfirmDelegate(method(:discard)), WatchUi.SLIDE_IMMEDIATE);
        } else {
            WatchUi.switchToView(new WatchUi.Confirmation(finishQuestion()), new ConfirmDelegate(method(:finish)), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function startDuel(id as Number, code as Number) as Void {
        var d = new Duel(_round, id, code, myName());
        _round.duel = d;
        _link = new AntLink(d, method(:onDuelChange));
        Storage.setValue("duel", [id, code]);
        WatchUi.requestUpdate();
    }

    function onDuelChange() as Void {
        var d = _round.duel;
        if (d != null && d.done() && !_round.done) {
            complete(false);
        }
        WatchUi.requestUpdate();
    }

    function finish() as Void {
        if (_round.hits.size() == 0) {
            discard();
        }
        var d = _round.duel;
        if (d != null) {
            d.finished = true;
            WatchUi.requestUpdate();
        } else {
            complete(false);
        }
    }

    function discard() as Void {
        _rec.discard();
        _round.clear();
        System.exit();
    }

    private function complete(provisional as Boolean) as Void {
        if (_rec.session == null) {
            _rec.start(_round);
        }
        _rec.finish(_round, provisional);
        History.add(_round, provisional);
        var up = uploader();
        up.queue(_round, provisional);
        up.flush();
        _round.clear();
        _round.done = true;
        buzz(true);
        WatchUi.requestUpdate();
    }

    private function finishQuestion() as String {
        var d = _round.duel;
        var n = _round.hits.size();
        if (d != null && d.oppTargets >= 0 && d.oppTargets != n) {
            return fmt(Rez.Strings.FinishMismatchQ, [d.oppName, d.oppTargets, n]);
        }
        return tr(Rez.Strings.FinishQ);
    }

    private function markPeg() as Void {
        if (_round.course < 0) {
            _round.course = History.courseHere();
        }
        _round.pegLoc = here();
        if (_rec.session == null) {
            _rec.start(_round);
            _round.start = Time.now().value();
            _rec.setTotal(_round.total());
        } else {
            _rec.closeLap(_round, _round.hits.size() - 1);
        }
        _round.pegSet = true;
        buzz(false);
        WatchUi.requestUpdate();
    }

    private function enterHit(index as Number, code as Number) as Void {
        if (index < 0) {
            _round.hits.add(code);
            _round.pegs.add(_round.pegColor);
            _round.locs.add(_round.pegLoc);
            _round.pegSet = false;
            _round.pegColor = defaultPeg();
        } else {
            _round.hits[index] = code;
        }
        _round.save();
        _rec.setTotal(_round.total());
        buzz(code == 1);
    }

    private function hitMenu(index as Number) as WatchUi.Menu2 {
        var target = index < 0 ? _round.hits.size() + 1 : index + 1;
        var focus = index < 0 ? 1 : _round.hits[index] - 1;
        var m = scoreMenu(fmt(Rez.Strings.Target, [target]), focus);
        for (var c = 1; c < Scoring.POINTS.size(); c++) {
            m.addItem(new ScoreItem(c, scoreLabel(c), Scoring.POINTS[c].toString(), Scoring.COLORS[c]));
        }
        return m;
    }

    private function correctionMenu() as WatchUi.Menu2 {
        var m = scoreMenu(tr(Rez.Strings.Correct), 0);
        for (var i = _round.hits.size() - 1; i >= 0; i--) {
            var code = _round.hits[i];
            m.addItem(new ScoreItem(i, (i + 1) + "  " + scoreLabel(code), Scoring.POINTS[code].toString(), Scoring.COLORS[code]));
        }
        return m;
    }

    private function scoreMenu(title as String, focus as Number) as WatchUi.CustomMenu {
        var h = System.getDeviceSettings().screenHeight;
        return new WatchUi.CustomMenu(h / 6, Graphics.COLOR_BLACK, {:title => new MenuTitle(title), :focus => focus, :focusItemHeight => h / 4});
    }

    private function colorMenu() as WatchUi.Menu2 {
        var m = new WatchUi.Menu2({:title => tr(Rez.Strings.PegColor), :focus => _round.pegColor - 1});
        for (var c = 1; c < Peg.COLORS.size(); c++) {
            m.addItem(new WatchUi.MenuItem(pegName(c), null, c, null));
        }
        return m;
    }

    private function buzz(special as Boolean) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate(special
                ? [new Attention.VibeProfile(100, 150), new Attention.VibeProfile(0, 100), new Attention.VibeProfile(100, 150)]
                : [new Attention.VibeProfile(50, 100)]);
        }
    }
}

class ScoreItem extends WatchUi.CustomMenuItem {
    private var _label as String;
    private var _points as String;
    private var _color as Number;

    function initialize(id as Number, label as String, points as String, color as Number) {
        CustomMenuItem.initialize(id, {});
        _label = label;
        _points = points;
        _color = color;
    }

    function draw(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var c = _color;
        var light = (c >> 16 & 0xFF) * 3 + (c >> 8 & 0xFF) * 6 + (c & 0xFF) > 1200;
        dc.setColor(c, c);
        dc.fillRectangle(0, 1, w, h - 2);
        var font = isFocused() ? Graphics.FONT_MEDIUM : Graphics.FONT_SMALL;
        dc.setColor(light ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 18 / 100, h / 2, font, _label, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w * 85 / 100, h / 2, font, _points, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class MenuTitle extends WatchUi.Drawable {
    private var _text as String;

    function initialize(text as String) {
        Drawable.initialize({});
        _text = text;
    }

    function draw(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 2 / 3, Graphics.FONT_SMALL, _text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class MenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _ctl as RoundDelegate;
    private var _kind as Symbol;
    private var _index as Number;

    function initialize(ctl as RoundDelegate, kind as Symbol, index as Number) {
        Menu2InputDelegate.initialize();
        _ctl = ctl;
        _kind = kind;
        _index = index;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        _ctl.onMenuItem(_kind, _index, item.getId());
    }
}

class ConfirmDelegate extends WatchUi.ConfirmationDelegate {
    private var _onYes as Method() as Void;

    function initialize(onYes as Method() as Void) {
        ConfirmationDelegate.initialize();
        _onYes = onYes;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _onYes.invoke();
        }
        return true;
    }
}

class NameDelegate extends WatchUi.TextPickerDelegate {
    function initialize() {
        TextPickerDelegate.initialize();
    }

    function onTextEntered(text as String, changed as Boolean) as Boolean {
        Properties.setValue("name", text.length() > 12 ? text.substring(0, 12) as String : text);
        return true;
    }
}
