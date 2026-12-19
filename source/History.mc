import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Time;

module History {
    const MAX = 50;
    const T_DATE = 0;
    const T_COURSE = 1;
    const T_TARGETS = 2;
    const T_TOTAL = 3;
    const T_KILLS = 4;
    const T_FIRST = 5;
    const T_OPP_TOTAL = 6;
    const T_OUTCOME = 7;
    const T_OPP_NAME = 8;
    const T_PROVISIONAL = 9;

    function load() as Array<Array> {
        var h = Storage.getValue("hist") as Array<Array>?;
        return h == null ? [] as Array<Array> : h;
    }

    function add(r as Round, provisional as Boolean) as Void {
        var d = r.duel;
        var h = load();
        h.add([
            Time.now().value(), r.course, r.hits.size(), r.total(),
            r.count(Scoring.KILL), r.count(Scoring.FIRST),
            d == null ? -1 : d.oppTotal, d == null ? 0 : d.outcome(),
            d == null ? "" : d.oppName, provisional
        ]);
        Storage.setValue("hist", (h.size() > MAX ? h.slice(1, null) : h) as Array<Storage.ValueType>);
    }

    function courseHere() as Number {
        var info = Position.getInfo();
        var loc = info.position;
        if (loc == null || info.accuracy < Position.QUALITY_POOR) {
            return -1;
        }
        var p = loc.toDegrees();
        var courses = Storage.getValue("courses") as Array<Array<Float>>?;
        if (courses == null) {
            courses = [] as Array<Array<Float>>;
        }
        var id = nearest(courses, p[0].toFloat(), p[1].toFloat(), 500.0);
        if (id < 0) {
            courses.add([p[0].toFloat(), p[1].toFloat()] as Array<Float>);
            Storage.setValue("courses", courses as Array<Storage.ValueType>);
            id = courses.size() - 1;
        }
        return id;
    }

    function nearest(courses as Array<Array<Float>>, lat as Float, lon as Float, maxMeters as Float) as Number {
        var best = -1;
        var bestDist = maxMeters;
        for (var i = 0; i < courses.size(); i++) {
            var dy = (courses[i][0] - lat) * 111320.0;
            var dx = (courses[i][1] - lon) * 111320.0 * Math.cos(Math.toRadians(lat));
            var dist = Math.sqrt(dx * dx + dy * dy).toFloat();
            if (dist <= bestDist) {
                best = i;
                bestDist = dist;
            }
        }
        return best;
    }
}
