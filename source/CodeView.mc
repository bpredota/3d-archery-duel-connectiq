import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class CodeView extends WatchUi.View {
    var digits as Array<Number> = [0, 0, 0, 0] as Array<Number>;
    var pos as Number = 0;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(w / 2, h * 22 / 100, Graphics.FONT_SMALL, tr(Rez.Strings.EnterCode), center);
        for (var i = 0; i < 4; i++) {
            var x = w / 2 + (i * 2 - 3) * w / 10;
            dc.setColor(i == pos ? Graphics.COLOR_ORANGE : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, h / 2, Graphics.FONT_NUMBER_MEDIUM, digits[i].toString(), center);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 78 / 100, Graphics.FONT_XTINY, tr(Rez.Strings.CodeHint), center);
    }

    function code() as Number {
        return digits[0] * 1000 + digits[1] * 100 + digits[2] * 10 + digits[3];
    }
}

class CodeDelegate extends WatchUi.BehaviorDelegate {
    private var _view as CodeView;
    private var _ctl as RoundDelegate;

    function initialize(view as CodeView, ctl as RoundDelegate) {
        BehaviorDelegate.initialize();
        _view = view;
        _ctl = ctl;
    }

    function onPreviousPage() as Boolean {
        return step(1);
    }

    function onNextPage() as Boolean {
        return step(9);
    }

    function onSelect() as Boolean {
        var v = _view;
        if (v.pos < 3) {
            v.pos++;
            WatchUi.requestUpdate();
        } else if (v.code() > 0) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            _ctl.startDuel(1, v.code());
        }
        return true;
    }

    function onBack() as Boolean {
        var v = _view;
        if (v.pos == 0) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        } else {
            v.pos--;
            WatchUi.requestUpdate();
        }
        return true;
    }

    private function step(by as Number) as Boolean {
        var v = _view;
        v.digits[v.pos] = (v.digits[v.pos] + by) % 10;
        WatchUi.requestUpdate();
        return true;
    }
}
