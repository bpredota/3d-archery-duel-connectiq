import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class HistoryView extends WatchUi.View {
    var page as Number = 0;
    private var _h as Array<Array>;

    function initialize() {
        View.initialize();
        _h = History.load();
    }

    function onUpdate(dc as Dc) as Void {
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        text(dc, h * 15 / 100, Graphics.FONT_SMALL, tr([Rez.Strings.HistRecent, Rez.Strings.HistBest, Rez.Strings.HistTrend, Rez.Strings.HistDuels][page]));
        var lines = _h.size() == 0 ? [tr(Rez.Strings.NoRounds)] as Array<String>
            : page == 0 ? recent()
            : page == 1 ? best()
            : page == 3 ? duels()
            : null;
        if (lines == null) {
            drawTrend(dc);
            return;
        }
        for (var i = 0; i < lines.size(); i++) {
            text(dc, h * (30 + i * 11) / 100, Graphics.FONT_XTINY, lines[i]);
        }
    }

    private function recent() as Array<String> {
        var lines = [] as Array<String>;
        for (var i = _h.size() - 1; i >= 0 && lines.size() < 5; i--) {
            var e = _h[i];
            var d = Gregorian.info(new Time.Moment(e[History.T_DATE] as Number), Time.FORMAT_SHORT);
            var o = e[History.T_OUTCOME] as Number;
            lines.add((d.day.toString() + "." + d.month + ". " + course(e) + "  " + e[History.T_TOTAL]
                + "  Ø" + dec1(avg(e)) + (o > 0 ? " " + tr(Rez.Strings.OutcomeShort).substring(o - 1, o) : "")) as String);
        }
        return lines;
    }

    private function best() as Array<String> {
        var totals = {} as Dictionary<Number, Number>;
        var bestAvg = 0.0;
        for (var i = 0; i < _h.size(); i++) {
            var e = _h[i];
            var c = e[History.T_COURSE] as Number;
            var t = e[History.T_TOTAL] as Number;
            var prev = totals[c];
            if (c >= 0 && (prev == null || t > prev)) {
                totals[c] = t;
            }
            if (avg(e) > bestAvg) {
                bestAvg = avg(e);
            }
        }
        var lines = [fmt(Rez.Strings.BestAvg, [dec1(bestAvg)])] as Array<String>;
        var keys = totals.keys();
        for (var i = 0; i < keys.size() && lines.size() < 5; i++) {
            lines.add(fmt(Rez.Strings.CourseBest, [keys[i] + 1, totals[keys[i]]]));
        }
        return lines;
    }

    private function duels() as Array<String> {
        var stats = {} as Dictionary<String, Array<Number>>;
        for (var i = 0; i < _h.size(); i++) {
            var o = _h[i][History.T_OUTCOME] as Number;
            var name = _h[i][History.T_OPP_NAME] as String;
            if (o > 0) {
                var s = stats[name];
                if (s == null) {
                    s = [0, 0, 0, 0] as Array<Number>;
                    stats[name] = s;
                }
                s[o]++;
            }
        }
        var lines = [] as Array<String>;
        var keys = stats.keys();
        for (var i = 0; i < keys.size() && i < 5; i++) {
            var s = stats[keys[i]] as Array<Number>;
            lines.add(fmt(Rez.Strings.DuelRecord, [keys[i], s[1], s[2], s[3]]));
        }
        return lines.size() == 0 ? [tr(Rez.Strings.NoDuels)] as Array<String> : lines;
    }

    private function drawTrend(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var n = _h.size() < 20 ? _h.size() : 20;
        var barW = w * 6 / 10 / 20;
        var left = w * 2 / 10;
        var bottom = h * 75 / 100;
        for (var i = 0; i < n; i++) {
            var bh = (avg(_h[_h.size() - n + i]) * (h * 40 / 100) / 20).toNumber();
            dc.fillRectangle(left + i * barW, bottom - bh, barW - 1, bh);
        }
        text(dc, h * 85 / 100, Graphics.FONT_XTINY, fmt(Rez.Strings.TrendNote, [n]));
    }

    private function avg(e as Array) as Float {
        var n = e[History.T_TARGETS] as Number;
        return n == 0 ? 0.0 : (e[History.T_TOTAL] as Number).toFloat() / n;
    }

    private function course(e as Array) as String {
        var c = e[History.T_COURSE] as Number;
        return tr(Rez.Strings.CourseShort) + (c < 0 ? "?" : (c + 1).toString());
    }

    private function text(dc as Dc, y as Number, font as Graphics.FontType, s as String) as Void {
        dc.drawText(dc.getWidth() / 2, y, font, s, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class HistoryDelegate extends WatchUi.BehaviorDelegate {
    private var _view as HistoryView;

    function initialize(view as HistoryView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.page = (_view.page + 1) % 4;
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.page = (_view.page + 3) % 4;
        WatchUi.requestUpdate();
        return true;
    }
}
