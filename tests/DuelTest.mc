import Toybox.Lang;
import Toybox.Test;

function exchange(a as Duel, b as Duel, times as Number) as Void {
    for (var i = 0; i < times; i++) {
        b.receive(a.next(), 0);
        a.receive(b.next(), 0);
    }
}

(:test)
function duelExchangesStatusAndNames(logger as Test.Logger) as Boolean {
    var a = new Duel(new Round([1, 2] as Array<Number>, [2, 2] as Array<Number>), 0, 1234, "fēnix 6S");
    var b = new Duel(new Round([4, 7] as Array<Number>, [2, 2] as Array<Number>), 1, 1234, "Enduro 3");
    exchange(a, b, 10);
    Test.assertEqual(a.oppName, "Enduro 3");
    Test.assertEqual(b.oppName, "fēnix 6S");
    Test.assertEqual(a.oppTotal, 10);
    Test.assertEqual(b.oppTotal, 36);
    Test.assertEqual(a.oppTargets, 2);
    Test.assert(!a.done());
    return true;
}

(:test)
function duelDoneOnlyWhenBothFinishedAndConfirmed(logger as Test.Logger) as Boolean {
    var a = new Duel(new Round([1, 2] as Array<Number>, [2, 2] as Array<Number>), 0, 1234, "A");
    var b = new Duel(new Round([4, 7] as Array<Number>, [2, 2] as Array<Number>), 1, 1234, "B");
    a.finished = true;
    exchange(a, b, 10);
    Test.assert(!a.done());
    Test.assert(!b.done());
    b.finished = true;
    exchange(a, b, 10);
    Test.assert(a.done());
    Test.assert(b.done());
    Test.assertEqual(a.outcome(), 1);
    Test.assertEqual(b.outcome(), 2);
    Test.assertEqual(a.result(false), fmt(Rez.Strings.ResultWin, ["36:10", "B"]));
    Test.assertEqual(b.result(true), fmt(Rez.Strings.ResultProv, [fmt(Rez.Strings.ResultLoss, ["10:36", "A"])]));
    return true;
}

(:test)
function duelTieMakesBothWinnersAndMarksSameName(logger as Test.Logger) as Boolean {
    var a = new Duel(new Round([1] as Array<Number>, [2] as Array<Number>), 0, 1, "Enduro 3");
    var b = new Duel(new Round([1] as Array<Number>, [2] as Array<Number>), 1, 1, "Enduro 3");
    exchange(a, b, 10);
    Test.assertEqual(a.outcome(), 3);
    Test.assertEqual(a.result(false), fmt(Rez.Strings.ResultTie, ["20:20", "Enduro 3 (2)"]));
    Test.assertEqual(a.oppName, "Enduro 3 (2)");
    return true;
}

(:test)
function duelIgnoresOwnAndMalformedMessages(logger as Test.Logger) as Boolean {
    var a = new Duel(new Round([] as Array<Number>, [] as Array<Number>), 0, 1, "A");
    Test.assert(!a.receive([1, 0, 5, 100, 0, 20, 1, 0] as Array<Number>, 0));
    Test.assert(!a.receive([9, 1, 5, 100, 0, 20, 1, 0] as Array<Number>, 0));
    Test.assert(a.receive([1, 1, 5, 44, 1, 20, 1, 0] as Array<Number>, 0));
    Test.assertEqual(a.oppTotal, 300);
    return true;
}
