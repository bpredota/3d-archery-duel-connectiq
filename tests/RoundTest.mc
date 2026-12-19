import Toybox.Lang;
import Toybox.Test;

(:test)
function roundTotalsAndRates(logger as Test.Logger) as Boolean {
    var r = new Round([1, 2, 7, 4] as Array<Number>, [2, 2, 1, 2] as Array<Number>);
    Test.assertEqual(r.total(), 46);
    Test.assertEqual(r.sumTo(2), 36);
    Test.assertEqual(r.avg(), 11.5);
    Test.assertEqual(r.count(Scoring.KILL), 1);
    Test.assertEqual(r.count(Scoring.FIRST), 2);
    Test.assertEqual(r.count(Scoring.MISS), 1);
    Test.assertEqual(r.rate(Scoring.FIRST), 50.0);
    return true;
}

(:test)
function emptyRoundHasZeroAverage(logger as Test.Logger) as Boolean {
    var r = new Round([] as Array<Number>, [] as Array<Number>);
    Test.assertEqual(r.avg(), 0.0);
    Test.assertEqual(r.rate(Scoring.KILL), 0.0);
    return true;
}

(:test)
function dec1RoundsWithLocaleSeparator(logger as Test.Logger) as Boolean {
    var sep = tr(Rez.Strings.Decimal);
    Test.assertEqual(dec1(17.25), "17" + sep + "3");
    Test.assertEqual(dec1(20.0), "20" + sep + "0");
    return true;
}

(:test)
function courseMatchesWithin500mOnly(logger as Test.Logger) as Boolean {
    var courses = [[47.0, 15.0], [47.1, 15.0]] as Array<Array<Float>>;
    Test.assertEqual(History.nearest(courses, 47.003, 15.0, 500.0), 0);
    Test.assertEqual(History.nearest(courses, 47.098, 15.0, 500.0), 1);
    Test.assertEqual(History.nearest(courses, 47.05, 15.0, 500.0), -1);
    return true;
}
