import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

module Scoring {
    const POINTS = [0, 20, 16, 14, 10, 8, 4, 0] as Array<Number>;
    const COLORS = [0, 0x0000AA, 0x005500, 0x0055FF, 0x00AA00, 0x00AAFF, 0x00FF00, 0xFF0000] as Array<Number>;
    const KILL = [1, 3, 5] as Array<Number>;
    const FIRST = [1, 2] as Array<Number>;
    const MISS = [7] as Array<Number>;
}

module Peg {
    const COLORS = [0, Graphics.COLOR_RED, Graphics.COLOR_BLUE, Graphics.COLOR_YELLOW, Graphics.COLOR_WHITE] as Array<Number>;
}

class Round {
    var hits as Array<Number>;
    var pegs as Array<Number>;
    var pegSet as Boolean = false;
    var pegColor as Number = 2;
    var done as Boolean = false;
    var duel as Duel? = null;
    var course as Number = -1;
    var locs as Array = [];
    var pegLoc as Array<Double>? = null;
    var start as Number = 0;

    function initialize(h as Array<Number>, p as Array<Number>) {
        hits = h;
        pegs = p;
    }

    function sumTo(n as Number) as Number {
        var t = 0;
        for (var i = 0; i < n; i++) {
            t += Scoring.POINTS[hits[i]];
        }
        return t;
    }

    function total() as Number {
        return sumTo(hits.size());
    }

    function avg() as Float {
        return hits.size() == 0 ? 0.0 : total().toFloat() / hits.size();
    }

    function count(codes as Array<Number>) as Number {
        var n = 0;
        for (var i = 0; i < hits.size(); i++) {
            if (codes.indexOf(hits[i]) >= 0) {
                n++;
            }
        }
        return n;
    }

    function rate(codes as Array<Number>) as Float {
        return hits.size() == 0 ? 0.0 : 100.0 * count(codes) / hits.size();
    }

    function save() as Void {
        Storage.setValue("round", [hits, pegs, course, locs, start] as Array<Storage.ValueType>);
    }

    function clear() as Void {
        Storage.deleteValue("round");
        Storage.deleteValue("duel");
    }
}

function dec1(x as Float) as String {
    var n = Math.round(x * 10).toNumber();
    return (n / 10).toString() + tr(Rez.Strings.Decimal) + (n % 10);
}

function scoreLabel(code as Number) as String {
    return tr([Rez.Strings.Kill1, Rez.Strings.Body1, Rez.Strings.Kill2, Rez.Strings.Body2, Rez.Strings.Kill3, Rez.Strings.Body3, Rez.Strings.Miss][code - 1]);
}

function pegName(color as Number) as String {
    return tr([Rez.Strings.PegRed, Rez.Strings.PegBlue, Rez.Strings.PegYellow, Rez.Strings.PegWhite][color - 1]);
}
