import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

class RoundView extends WatchUi.View {
    private var _round as Round;
    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize(round as Round) {
        View.initialize();
        _round = round;
    }

    function onShow() as Void {
        _timer.start(method(:tick), 30000, true);
    }

    function onHide() as Void {
        _timer.stop();
    }

    function tick() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var d = _round.duel;
        if (_round.done) {
            drawSummary(dc);
        } else if (d != null && d.finished) {
            drawSync(dc, d);
        } else {
            drawRound(dc);
        }
    }

    private function drawRound(dc as Dc) as Void {
        var r = _round;
        var d = r.duel;
        var cx = dc.getWidth() / 2;
        var h = dc.getHeight();
        var n = r.hits.size();

        var acc = Position.getInfo().accuracy;
        dc.setColor(acc >= Position.QUALITY_USABLE ? Graphics.COLOR_GREEN : acc == Position.QUALITY_POOR ? Graphics.COLOR_YELLOW : Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        text(dc, h * 13 / 100, Graphics.FONT_MEDIUM, fmt(Rez.Strings.Target, [n + 1]));

        var name = pegName(r.pegColor);
        var y = h * 27 / 100;
        var tw = dc.getTextWidthInPixels(name, Graphics.FONT_SMALL);
        dc.setColor(Peg.COLORS[r.pegColor], Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx - tw / 2 - 4, y, 6);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + 8, y, Graphics.FONT_SMALL, name, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var last = n == 0 ? "-" : Scoring.POINTS[r.hits[n - 1]].toString();
        var stats = fmt(Rez.Strings.Stats, [dec1(r.avg()), last]);
        if (d == null) {
            text(dc, h * 45 / 100, Graphics.FONT_NUMBER_MEDIUM, r.total().toString());
            text(dc, h * 65 / 100, Graphics.FONT_SMALL, stats);
        } else {
            var diff = r.total() - d.oppTotal;
            var lead = d.oppTargets < 0 ? "" : "  " + (diff > 0 ? "+" : "") + diff;
            text(dc, h * 42 / 100, Graphics.FONT_MEDIUM, tr(Rez.Strings.Me) + " " + r.total() + lead);
            text(dc, h * 56 / 100, Graphics.FONT_SMALL, opponentLine(d));
            text(dc, h * 70 / 100, Graphics.FONT_SMALL, stats);
        }
        text(dc, h * 84 / 100, Graphics.FONT_XTINY, tr(r.pegSet ? Rez.Strings.HintHit : Rez.Strings.HintPeg));
    }

    private function opponentLine(d as Duel) as String {
        if (d.oppTargets < 0) {
            return (d.id == 0 ? "Code" : tr(Rez.Strings.Searching)) + " " + d.code;
        }
        var s = fmt(Rez.Strings.OppStatus, [d.oppName, d.oppTotal, d.oppTargets]);
        var age = (Time.now().value() - d.oppSeen) / 60;
        return age > 0 ? fmt(Rez.Strings.Ago, [s, age]) : s;
    }

    private function drawSync(dc as Dc, d as Duel) as Void {
        var h = dc.getHeight();
        text(dc, h * 25 / 100, Graphics.FONT_SMALL, tr(Rez.Strings.SyncWith));
        text(dc, h * 37 / 100, Graphics.FONT_SMALL, d.oppName);
        text(dc, h * 55 / 100, Graphics.FONT_TINY, d.oppFinal == null ? fmt(Rez.Strings.Playing, [opponentLine(d)]) : tr(Rez.Strings.Waiting));
        text(dc, h * 78 / 100, Graphics.FONT_XTINY, tr(Rez.Strings.SkipSync));
    }

    private function drawSummary(dc as Dc) as Void {
        var r = _round;
        var d = r.duel;
        var h = dc.getHeight();
        var title = tr(Rez.Strings.RoundDone);
        var lines = [
            fmt(Rez.Strings.SumTargets, [r.hits.size()]),
            fmt(Rez.Strings.SumPoints, [r.total()]),
            fmt(Rez.Strings.SumAvg, [dec1(r.avg())]),
            fmt(Rez.Strings.SumKill, [r.rate(Scoring.KILL).format("%.0f")]),
            fmt(Rez.Strings.SumFirst, [r.rate(Scoring.FIRST).format("%.0f")]),
            fmt(Rez.Strings.SumMisses, [r.count(Scoring.MISS)])
        ];
        if (d != null) {
            var o = d.outcome();
            title = tr([Rez.Strings.Win, Rez.Strings.Loss, Rez.Strings.Tie][o - 1]);
            var opp = d.oppName + " " + d.oppTotal;
            lines.add(d.done() ? opp : fmt(Rez.Strings.ProvShort, [opp]));
        }
        text(dc, h * 15 / 100, Graphics.FONT_SMALL, title);
        for (var i = 0; i < lines.size(); i++) {
            text(dc, h * (26 + i * 9) / 100, Graphics.FONT_TINY, lines[i]);
        }
    }

    private function text(dc as Dc, y as Number, font as Graphics.FontType, s as String) as Void {
        dc.drawText(dc.getWidth() / 2, y, font, s, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
